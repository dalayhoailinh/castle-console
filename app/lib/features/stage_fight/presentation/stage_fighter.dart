import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/hero_stages.dart';
import '../../autopilot/domain/hero_goals.dart';
import '../../logs/domain/entities/log_entry.dart';
import '../../session/domain/entities/session_status.dart';
import '../../settings/domain/entities/account_settings.dart';
import '../domain/campaign.dart';
import '../domain/entities/fight.dart';
import '../domain/entities/ladder_record.dart';
import '../domain/goal_tree.dart';
import '../domain/ladder_climb.dart';
import '../domain/repositories/stage_fight_gateway.dart';
import '../domain/stage_search.dart';
import 'stage_fight_texts.dart';

part 'stage_fight_state.dart';

class StageFighter extends Cubit<StageFightState> {
  static const answerWithin = Duration(seconds: 30);
  static const retryAfter = Duration(minutes: 10);
  static const msPerTick = 50; // 0.1 s of battle at 2x
  static const perWave = Duration(seconds: 8);
  static const slackSeconds = (2, 6);
  static const simVersion = 21;

  final AccountSettings Function() settings;
  final AccountState Function() numbers;
  final SessionStatus Function() status;
  final void Function(LogLevel level, String text) log;
  final void Function(LadderRecord record) record;
  final GameTables tables;
  final StageFightGateway gateway;
  final bool Function() holdsNewFight;
  final Random _rng;
  final DateTime Function() _now;
  late final StreamSubscription<FightReply> _replies;
  late final StreamSubscription<SessionStatus> _statuses;
  late final StreamSubscription<Object?> _clock;

  String? _planKey;
  (String, LordShort, Lineup?)? _stuck;
  final _lost = <String, String>{}; // stage and team -> forms lost with
  final _candidates = <String, List<List<int>>>{};
  int? _serverVersion;
  int? _dllVersion;
  HeroStage? _pending;
  DateTime? _sentAt;
  DateTime? _blockedUntil;
  String? _dryLogged;
  int _treeRun = 0;
  Timer? _end;
  (bool, bool)? _replay;

  StageFighter({
    required this.settings,
    required this.numbers,
    required this.status,
    required this.log,
    this.record = _skip,
    required this.tables,
    required this.gateway,
    this.holdsNewFight = _free,
    required Stream<FightReply> replies,
    required Stream<SessionStatus> statuses,
    required Stream<Object?> clock,
    Random? rng,
    DateTime Function()? now,
  }) : _rng = rng ?? Random(),
       _now = now ?? DateTime.now,
       super(const StageFightState()) {
    _replies = replies.listen(_onReply);
    _statuses = statuses.listen((s) {
      if (s is! SessionInGame) _drop();
    });
    _clock = clock.listen((_) => tick());
  }

  Map<int, HeroGoal> get goals =>
      settings().flag(BoolSetting.stageFight) ? state.goals : const {};

  int get staminaHeld {
    final target = state.target;
    final goal = state.goal;
    if (target == null || goal == null) return 0;
    if (goal.steps.isNotEmpty) return 0;
    return target.stamina;
  }

  // Server drops us on other requests mid fight
  bool get inBattle => _pending != null;

  void tick() {
    final s = settings();
    if (!s.flag(BoolSetting.stageFight) || !gateway.canSimulate) {
      _treeRun++;
      if (state.target != null) emit(const StageFightState());
      return;
    }
    if (status() is! SessionInGame) return;
    final now = _now();
    final account = numbers();
    final stages = account.heroStages;
    if (stages == null || account.heroes == null || account.bag == null) {
      return;
    }
    final working = Campaign.working(account, s, state.goals, tables);
    if (working != state.working) {
      emit(state.copy(working: working, idle: working == null));
    }
    if (_dllVersion == null) {
      unawaited(_checkVersion());
      return;
    }
    final version = _serverVersion ?? simVersion;
    if (_dllVersion != simVersion || version != simVersion) {
      _note(StageFightTexts.versionMismatch(_dllVersion!, version));
      return;
    }
    if (_pending != null) {
      final sent = _sentAt;
      if (_end == null && sent != null && now.difference(sent) > answerWithin) {
        log(LogLevel.warning, StageFightTexts.noAnswer(tables, _pending!));
        _pending = null;
        _blockedUntil = now.add(retryAfter);
      }
      return;
    }
    final target = Campaign.target(
      account,
      tables,
      mode: s.number(IntSetting.stageMode),
    );
    if (target == null) {
      _note(StageFightTexts.allPassed);
      return;
    }
    final held = state.goal;
    final reached =
        held != null &&
        held.steps.isNotEmpty &&
        Campaign.reached(held.forms, account);
    final key = _keyOf(target, account, s);
    if ((key != _planKey || reached) && !state.searching) {
      _planKey = key;
      unawaited(_search(target, account));
      return;
    }
    final goal = state.goal;
    final active = state.target;
    if (state.searching || active == null) return;
    if (goal == null || goal.steps.isNotEmpty) return;
    _fight(active, goal, s, stages.staminaConfirmed(now), now);
  }

  static String _keyOf(HeroStage aim, AccountState account, AccountSettings s) {
    final stages = account.heroStages;
    return [
      aim.mode,
      aim.point,
      stages?.normalReached,
      stages?.eliteReached,
      s.list(ListSetting.keepStars).join('.'),
      Campaign.rosterOf(account),
    ].join('|');
  }

  Future<void> _checkVersion() async {
    try {
      _dllVersion = await gateway.simVersion();
    } catch (error) {
      _dllVersion = -1;
      log(LogLevel.warning, StageFightTexts.simFailed(error));
    }
  }

  Future<void> _search(HeroStage aim, AccountState account) async {
    if (state.target == null) {
      _emit(aim: aim, target: aim, searching: true);
    }
    emit(state.copy(searching: true, ladder: StageFightTexts.searching(aim)));
    final firsts = <HeroStage, Lineup?>{};
    final tried = <RungTry>[];
    final climb = LadderClimb(
      gateway: gateway,
      tables: tables,
      keepStars: settings().list(ListSetting.keepStars).toSet(),
      memory: _candidates,
      lost: (stage, team, forms) =>
          _lost[Campaign.teamOf(stage, team)] == Campaign.formsOf(team, forms),
      onRung: (rung) {
        tried.add(rung);
        if (rung.rung == 0 || !firsts.containsKey(rung.stage)) {
          firsts[rung.stage] = rung.best;
        }
        if (isClosed) return;
        emit(
          state.copy(
            lineup: rung.rung == 0 && rung.stage == state.aim
                ? rung.best
                : null,
            ladder: StageFightTexts.tried(tables, rung),
          ),
        );
      },
    );
    final LadderRoute route;
    HeroStage? swapped;
    try {
      final stuckKey = [
        aim.mode,
        aim.point,
        settings().list(ListSetting.keepStars).join('.'),
        Campaign.rosterOf(account),
      ].join('|');
      final LadderRoute first;
      if (_stuck case (final key, final short, final best)
          when key == stuckKey) {
        first = short;
        firsts[aim] = best;
      } else {
        first = await climb.route(aim, account);
        _stuck = first is LordShort ? (stuckKey, first, firsts[aim]) : null;
      }
      final other = first is LordShort ? _otherMode(aim, account) : null;
      if (other != null && !isClosed) {
        emit(state.copy(ladder: StageFightTexts.swapping(aim, other)));
        final second = await climb.route(other, account);
        if (second is! LordShort) swapped = other;
        route = swapped == null ? first : second;
      } else {
        route = first;
      }
    } catch (error) {
      if (isClosed) return;
      _emit(aim: aim, target: aim, note: '$error');
      log(LogLevel.warning, StageFightTexts.simFailed(error));
      return;
    }
    if (isClosed) return;
    record(LadderSearched(_now(), account.lordLevel ?? 0, tried, route));
    final at = swapped ?? aim;
    final why = swapped == null ? null : StageFightTexts.swapped(aim, at);
    switch (route) {
      case FightAim(:final pick):
        _emit(
          aim: at,
          target: at,
          lineup: firsts[at],
          goal: pick.goal,
          ladder: StageFightTexts.chose(pick),
          note: why,
        );
      case FightOnTheWay(:final aimPick, :final stage, :final pick):
        _emit(
          aim: at,
          aimGoal: aimPick.goal,
          target: stage,
          lineup: firsts[stage],
          goal: pick.goal,
          ladder: StageFightTexts.chose(pick),
          note: why,
        );
      case LordShort(:final other):
        _emit(
          aim: aim,
          target: aim,
          lineup: firsts[aim],
          note: StageFightTexts.lordShort(aim, other),
          waiting: Campaign.whileWaiting(
            firsts[aim]?.team ?? const [],
            account,
            settings().list(ListSetting.keepStars).toSet(),
            tables,
          ),
          noTree: true,
        );
    }
  }

  HeroStage? _otherMode(HeroStage aim, AccountState account) => Campaign.target(
    account,
    tables,
    mode: aim.mode == HeroStages.eliteMode
        ? HeroStages.normalMode
        : HeroStages.eliteMode,
  );

  void _fight(
    HeroStage target,
    SearchGoal goal,
    AccountSettings s,
    int stamina,
    DateTime now,
  ) {
    final blocked = _blockedUntil;
    if (blocked != null && blocked.isAfter(now) || holdsNewFight()) return;
    if (stamina < target.stamina + s.number(IntSetting.stageKeepStamina)) {
      return;
    }
    final stage = target;
    if (!s.flag(BoolSetting.sendActions)) {
      if (_dryLogged != _planKey) {
        _dryLogged = _planKey;
        log(LogLevel.info, StageFightTexts.dryRun(tables, stage, goal));
      }
      return;
    }
    if (!gateway.enter(stage.mode, stage.point, goal.team)) return;
    _pending = stage;
    _sentAt = now;
    log(LogLevel.info, StageFightTexts.entering(tables, stage, goal));
  }

  void _onReply(FightReply reply) {
    switch (reply) {
      case SimVersionSeen(:final version):
        _serverVersion = version;
      case FightStarted(:final start):
        final stage = _pending;
        if (stage == null) return;
        if (start == null || start.result != 0) {
          log(
            LogLevel.warning,
            StageFightTexts.refused(tables, stage, start?.result),
          );
          _pending = null;
          _blockedUntil = _now().add(retryAfter);
          return;
        }
        unawaited(_finish(start, stage));
      case FightEnded(:final stars):
        final stage = _pending;
        if (stage == null) return;
        log(
          stars > 0 ? LogLevel.info : LogLevel.warning,
          StageFightTexts.result(tables, stage, stars),
        );
        if ((state.goal, _replay) case (
          final goal?,
          (final won, final timed),
        )) {
          record(LadderFought(_now(), stage, goal, won, timed, stars));
        }
        if (state.goal case final goal? when stars == 0) {
          _lost[Campaign.teamOf(stage, goal.team)] = Campaign.formsOf(
            goal.team,
            goal.now,
          );
        }
        _pending = null;
        _replay = null;
        _planKey = null;
    }
  }

  Future<void> _finish(FightStart start, HeroStage stage) async {
    final began = _now();
    final FightResult result;
    final bool timed;
    try {
      (result, timed) = await gateway.replay(start);
    } catch (error) {
      log(LogLevel.warning, StageFightTexts.simFailed(error));
      _pending = null;
      _blockedUntil = _now().add(retryAfter);
      return;
    }
    if (isClosed || _pending != stage) return;
    _replay = (result.isWin, timed);
    final (low, high) = slackSeconds;
    final real =
        Duration(milliseconds: result.ticks * msPerTick) +
        perWave * result.waves +
        Duration(seconds: low + _rng.nextInt(high - low + 1));
    final left = real - _now().difference(began);
    log(
      result.isWin ? LogLevel.info : LogLevel.warning,
      StageFightTexts.fighting(tables, stage, result, real, timed: timed),
    );
    _sentAt = _now();
    _end = Timer(left.isNegative ? Duration.zero : left, () {
      _end = null;
      if (status() is! SessionInGame || _pending != stage) return;
      gateway.finish(start.battleId, result);
      _sentAt = _now();
    });
  }

  void _note(String text) {
    if (state.note == text) return;
    _emit(
      aim: state.aim,
      aimGoal: state.aimGoal,
      target: state.target,
      lineup: state.lineup,
      goal: state.goal,
      note: text,
      ladder: state.ladder,
      keepTree: true,
    );
  }

  void _emit({
    HeroStage? aim,
    SearchGoal? aimGoal,
    HeroStage? target,
    Lineup? lineup,
    SearchGoal? goal,
    bool searching = false,
    String? note,
    String? ladder,
    Map<int, HeroGoal> waiting = const {},
    bool keepTree = false,
    bool noTree = false,
  }) {
    final account = numbers();
    final goals = Campaign.mergedGoals([?aimGoal, ?goal], account, waiting);
    emit(
      StageFightState(
        aim: aim,
        aimGoal: aimGoal,
        target: target,
        lineup: lineup,
        goal: goal,
        goals: goals,
        tree: noTree ? null : state.tree,
        working: state.working,
        growing: keepTree ? state.growing : target != null && !noTree,
        searching: searching,
        note: note,
        ladder: ladder,
      ),
    );
    final root = aim ?? target;
    if (noTree) _treeRun++;
    if (keepTree || noTree || root == null || target == null) return;
    unawaited(
      _grow(root, account, searching || goal == null ? null : target, {
        if (aim != null) (aim.mode, aim.point): ?aimGoal,
        (target.mode, target.point): ?goal,
      }),
    );
  }

  Future<void> _grow(
    HeroStage aim,
    AccountState account,
    HeroStage? fought,
    Map<(int, int), SearchGoal> chosen,
  ) async {
    final run = ++_treeRun;
    final tree = await GoalTree.build(
      aim: aim,
      state: account,
      tables: tables,
      fought: fought,
      chosen: chosen,
    );
    if (isClosed || run != _treeRun) return;
    emit(state.copy(tree: tree));
  }

  static void _skip(LadderRecord record) {}
  static bool _free() => false;

  void _drop() {
    _end?.cancel();
    _end = null;
    _pending = null;
    _replay = null;
    _serverVersion = null;
  }

  @override
  Future<void> close() async {
    _drop();
    await _replies.cancel();
    await _statuses.cancel();
    await _clock.cancel();
    return super.close();
  }
}
