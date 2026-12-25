import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/account_state/domain/entities/social.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/protection_planner.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

const tables = GameTables(
  itemEffects: {
    1146: ItemEffect(14, 1, 240),
    1053: ItemEffect(14, 1, 4320),
    1147: ItemEffect(14, 2, 240),
    1043: ItemEffect(13, 1, 100),
    2032: ItemEffect(19, 1, 0),
    2999: ItemEffect(19, 6, 0),
  },
);

AccountState ready({Map<int, int> bag = const {1146: 2, 1053: 1}}) =>
    const AccountState()
        .apply(const BuffsLoaded([]))
        .apply(BagPartLoaded(first: true, items: bag));

AccountState attackComing(AccountState s, {int kind = 5}) => s.apply(
  WatchLineAdded(WatchLine(lineId: 1, kind: kind, arrivesAt: at(1040))),
);

void main() {
  const settings = AccountSettings();
  final now = at(1000);

  List<Intent> decide(
    AccountState state, {
    AccountSettings s = settings,
    String? lordName,
    Set<int> helpSent = const {},
  }) => AutoPlanner.decide(
    state: state,
    settings: s,
    tables: tables,
    now: now,
    lordName: lordName,
    helpSent: helpSent,
  );

  group('planner', () {
    test('nothing before the buffs and the bag arrived', () {
      expect(decide(const AccountState()), isEmpty);
      final attacked = decide(attackComing(const AccountState())).single;
      expect(attacked.blocked, const CoverUnknown());
    });

    test('an attack coming and no shield: the shortest shield, urgent', () {
      final intent = decide(attackComing(ready())).single;
      expect(intent.action, const UseItemAction(1146, 1));
      expect(intent.urgent, isTrue);
      expect(intent.why, isA<ThreatComing>());
    });

    test('longer first, or the chosen shield while the bag has it', () {
      final longer = settings.withFlag(BoolSetting.longerShield, true);
      expect(
        decide(attackComing(ready()), s: longer).single.action,
        const UseItemAction(1053, 1),
      );
      final chosen = settings.withNumber(IntSetting.preferredShield, 1053);
      expect(
        decide(attackComing(ready()), s: chosen).single.action,
        const UseItemAction(1053, 1),
      );
    });

    test('chosen shield gone: the nearer length with more of it', () {
      const ladder = GameTables(
        itemEffects: {
          1302: ItemEffect(14, 1, 10),
          1146: ItemEffect(14, 1, 240),
          1051: ItemEffect(14, 1, 480),
          1052: ItemEffect(14, 1, 1440),
        },
      );
      int? pick(Map<int, int> bag, int chosen) => ProtectionPlanner.pickShield(
        bag,
        ladder,
        preferred: chosen,
        longerFirst: false,
      );
      expect(pick({1051: 1, 1052: 9}, 1146), 1051, reason: '4 h out: 8 h');
      expect(pick({1052: 9}, 1146), 1052, reason: '8 h out too: 24 h');
      expect(pick({1146: 7, 1052: 2}, 1051), 1146, reason: 'more of 4 h');
      expect(pick({1146: 2, 1052: 7}, 1051), 1052, reason: 'more of 24 h');
      expect(pick({1302: 50, 1051: 1}, 1146), 1051, reason: 'not the candy');
      expect(pick({1302: 50}, 1146), 1302, reason: 'nothing else');
    });

    test('a shield already running: nothing to do', () {
      final shielded = attackComing(ready()).apply(
        BuffsLoaded([
          Buff(
            buffId: 2,
            itemId: 1053,
            kind: BuffKind.shield,
            endsAt: at(9000),
          ),
        ]),
      );
      expect(decide(shielded), isEmpty);
    });

    test('the shield log: a broken shield counts as none', () {
      final broken = attackComing(ready()).apply(
        ShieldLogLoaded([
          ShieldLogEntry(itemId: 1146, begin: at(900), end: at(950)),
        ]),
      );
      expect(decide(broken).single.action, const UseItemAction(1146, 1));
      final running = attackComing(
        ready(),
      ).apply(ShieldLogLoaded([ShieldLogEntry(itemId: 1146, begin: at(900))]));
      expect(decide(running), isEmpty);
    });

    test('a shield ending first, or broken after our use: a new one', () {
      AccountState shielded(int until, int arrives) => ready()
          .apply(
            BuffsLoaded([
              Buff(
                buffId: 1,
                itemId: 1146,
                kind: BuffKind.shield,
                name: null,
                endsAt: at(until),
              ),
            ]),
          )
          .apply(
            WatchLineAdded(
              WatchLine(lineId: 1, kind: 5, arrivesAt: at(arrives)),
            ),
          );
      expect(decide(shielded(1030, 1040)).single.why, isA<ThreatComing>());
      expect(decide(shielded(1045, 1040)), isEmpty);
      expect(decide(shielded(1300, 1400)), isEmpty, reason: 'far from over');

      final broken = attackComing(ready()).apply(
        ShieldLogLoaded([
          ShieldLogEntry(itemId: 1146, begin: at(981), end: at(990)),
        ]),
      );
      final intents = AutoPlanner.decide(
        state: broken,
        settings: settings,
        tables: tables,
        now: now,
        ownShield: Protection(at(980), at(980 + 4 * 3600)),
      );
      expect(intents.single.action, const UseItemAction(1146, 1));
    });

    test('exposed: before the login list, or an enemy on a bare castle', () {
      bool exposed(AccountState s) =>
          ProtectionPlanner.exposed(s, settings, tables, now);
      final known = ready().apply(const WatchListEnded());
      expect(exposed(ready()), isTrue);
      expect(exposed(known), isFalse);
      expect(exposed(attackComing(known)), isTrue);
      expect(exposed(attackComing(known, kind: 27)), isFalse);
    });

    test('blocked: prisoners held, or no shield in the bag', () {
      AccountState holding(AccountState s) => s.apply(
        const PrisonersLoaded(Prison(prisoners: 2, highestLevel: 30)),
      );
      expect(
        decide(holding(attackComing(ready(), kind: 8))).single.blocked,
        const HoldingPrisoners(2),
      );
      final attacked = decide(holding(attackComing(ready()))).single;
      expect(attacked.action, const UseItemAction(1146, 1));

      final empty = attackComing(ready(bag: const {5: 1}));
      final intent = decide(empty).single;
      expect(intent.action, isNull);
      expect(intent.blocked, const NoneInBag(Cover.shield));
    });

    test('always on: replaced when it is about to end', () {
      final always = settings.withFlag(BoolSetting.alwaysShield, true);
      final soon = ready().apply(
        BuffsLoaded([
          Buff(
            buffId: 2,
            itemId: 1146,
            kind: BuffKind.shield,
            endsAt: at(1200),
          ),
        ]),
      );
      expect(decide(soon, s: always).single.why, isA<EndingSoon>());
      expect(decide(soon), isEmpty, reason: 'off by default');
    });

    group('before a maintenance mail', () {
      final mailAt = DateTime.utc(2026, 12, 15, 9, 16);
      final near = DateTime.utc(2026, 12, 15, 9, 21);
      final always = settings.withFlag(BoolSetting.alwaysShield, true);

      AccountState announced({
        int bag4h = 2,
        int bag3d = 1,
        int endsMinute = 33,
      }) => ready(bag: {1146: bag4h, 1053: bag3d})
          .apply(
            BuffsLoaded([
              Buff(
                buffId: 2,
                itemId: 1146,
                kind: BuffKind.shield,
                endsAt: DateTime.utc(2026, 12, 15, 9, endsMinute),
              ),
            ]),
          )
          .apply(
            MailReceived(
              MailSummary(
                id: 9,
                at: mailAt,
                sender: '',
                title: 'Thông báo bảo trì',
                content:
                    'Khởi động lại vào [12/15/2026 04:30 (GMT-5)]. '
                    'Dự kiến thời gian 5 phút.',
              ),
            ),
          );

      List<Intent> plan(
        AccountState state, {
        DateTime? at,
        AccountSettings? s,
      }) => AutoPlanner.decide(
        state: state,
        settings: s ?? always,
        tables: tables,
        now: at ?? near,
        lordName: null,
        helpSent: const {},
      ).where((i) => i.key.startsWith('shield')).toList();

      test('ends before 5 min after it: the shortest that reaches', () {
        final intent = plan(announced()).single;
        expect(
          intent.why,
          MaintenanceComing(
            DateTime.utc(2026, 12, 15, 9, 30),
            DateTime.utc(2026, 12, 15, 9, 35),
          ),
        );
        expect(intent.action, const UseItemAction(1146, 1));
        expect(
          plan(announced(bag4h: 0)).single.action,
          const UseItemAction(1053, 1),
        );
      });

      test('covered to 09:40, too early, or always-on off: nothing', () {
        expect(plan(announced(endsMinute: 40)), isEmpty);
        expect(plan(announced(), at: mailAt), isEmpty, reason: '14 min before');
        expect(plan(announced(), s: settings), isEmpty);
      });
    });

    test('anti-scout only when asked; a scout line counts', () {
      final scout = attackComing(ready(bag: const {1147: 1}), kind: 8);
      final asked = settings
          .withFlag(BoolSetting.antiOnScout, true)
          .withFlag(BoolSetting.shieldOnScout, false);
      expect(
        decide(scout, s: asked).single.action,
        const UseItemAction(1147, 1),
      );
    });

    test('recall: gathering troops while an attack comes; '
        'the game returns standing troops only', () {
      final marching = attackComing(ready()).apply(
        MarchesLoaded([
          March(
            slot: 0,
            kind: 7,
            troops: 100,
            zone: 1,
            point: 1,
            endsAt: at(2000),
          ),
          March(
            slot: 1,
            kind: 5,
            troops: 100,
            zone: 1,
            point: 1,
            endsAt: at(2000),
          ),
          March(
            slot: 2,
            kind: 2,
            troops: 100,
            zone: 1,
            point: 1,
            endsAt: at(2000),
          ),
        ]),
      );
      final recalls = decide(marching)
          .where((i) => i.action is RecallAction || i.action is WithdrawAction);
      expect(recalls.map((i) => i.action), [
        const RecallAction(2),
      ], reason: 'on its way: recalled free once it gathers');
      expect(recalls.single.urgent, isTrue);
    });

    test('guild help: once per running queue, not when already asked', () {
      final busy = ready()
          .apply(const GuildIdLoaded(id: 5))
          .apply(
            BuildQueuesLoaded([
              BuildQueue(
                kind: BuildQueueKind.construct,
                x: 0,
                y: 0,
                buildId: 2,
                level: 25,
                endsAt: at(5000),
              ),
            ]),
          )
          .apply(
            ResearchLoaded(
              ResearchState(
                levels: const {},
                runningId: 167,
                targetLevel: 6,
                endsAt: at(5000),
              ),
            ),
          );
      final helps = decide(busy).where((i) => i.action is AskHelpAction);
      expect(helps.map((i) => i.action), [
        const AskHelpAction(1),
        const AskHelpAction(0),
      ]);
      expect(helps.every((i) => i.oncePerSession), isTrue);

      final asked = busy.apply(
        const GuildHelpsLoaded([
          HelpRequest(
            serial: 1,
            player: 'Me',
            kind: 1,
            eventId: 2,
            level: 25,
            helped: 0,
            helpMax: 30,
          ),
        ]),
      );
      expect(
        decide(asked, lordName: 'Me').where((i) => i.action is AskHelpAction),
        hasLength(1),
      );
      expect(
        decide(busy.apply(const GuildIdLoaded(id: 0))),
        isEmpty,
        reason: 'no guild',
      );
    });

    test('helping others: the whole list once, like the game', () {
      HelpRequest asking(int serial) => HelpRequest(
        serial: serial,
        player: 'P$serial',
        kind: 1,
        eventId: 2,
        level: 3,
        helped: 0,
        helpMax: 30,
      );
      final guild = const AccountState().apply(const GuildIdLoaded(id: 5));
      List<Intent> helping(
        AccountState state, {
        AccountSettings s = settings,
        Set<int> sent = const {},
      }) => decide(
        state,
        s: s,
        helpSent: sent,
      ).where((i) => i.action is HelpOthersAction).toList();

      expect(helping(guild.apply(const GuildHelpsLoaded([]))), isEmpty);
      final many = guild.apply(
        GuildHelpsLoaded([for (var i = 1; i <= 35; i++) asking(i)]),
      );
      final intent = helping(many).single;
      expect(
        intent.action,
        HelpOthersAction([for (var i = 1; i <= 35; i++) i]),
      );
      expect(intent.why, const OthersAsking(35));
      expect(intent.delay, const Duration(seconds: 30));
      expect(intent.urgent, isFalse);
      expect(
        helping(many, sent: {for (var i = 1; i <= 35; i++) i}),
        isEmpty,
        reason: 'sent once: the game clears its list after sending',
      );
      final rest = helping(many, sent: {for (var i = 1; i <= 30; i++) i});
      expect(rest.single.action, HelpOthersAction([31, 32, 33, 34, 35]));
      expect(rest.single.key, isNot(intent.key));
      expect(
        helping(many, s: settings.withFlag(BoolSetting.helpOthers, false)),
        isEmpty,
      );
      expect(
        helping(many.apply(const GuildIdLoaded(id: 0))),
        isEmpty,
        reason: 'no guild',
      );

      final full = many.apply(
        const GuildHelped(serials: [], coinsToday: 40000, coins: 9),
      );
      expect(full.social.helpBarFull, isTrue);
      expect(helping(full).single.delay, const Duration(minutes: 5));
      expect(helping(full).single.why, const OthersAsking(35, slow: true));
      expect(
        helping(
          full,
          s: settings.withFlag(BoolSetting.slowHelp, false),
        ).single.delay,
        const Duration(seconds: 30),
      );
    });

    test(
      'guild gifts: the list once, then each unopened box, oldest first',
      () {
        GuildGift box(int serial, int status) => GuildGift(
          serial: serial,
          status: status,
          receivedAt: at(serial),
          boxId: 2577,
          itemId: 0,
          count: 0,
          sender: '',
        );
        final guild = const AccountState().apply(const GuildIdLoaded(id: 5));
        List<AutoAction?> gifts(
          AccountState state, {
          AccountSettings s = settings,
        }) => [
          for (final i in decide(state, s: s))
            if (i.action
                case LoadGiftsAction() ||
                    OpenGiftAction() ||
                    OpenAllGiftsAction() ||
                    DeleteGiftsAction())
              i.action,
        ];

        final load = decide(guild).where((i) => i.action is LoadGiftsAction);
        expect(load.single.oncePerSession, isTrue);
        final listed = guild.apply(
          GuildGiftsLoaded([
            box(3, GuildGift.unopened),
            box(2, GuildGift.opened),
            box(1, GuildGift.unopened),
          ], firstPage: true),
        );
        expect(gifts(listed), [
          const OpenGiftAction(1),
          const OpenGiftAction(3),
          const DeleteGiftsAction(),
        ]);
        final clear = decide(listed)
            .where((i) => i.action is DeleteGiftsAction);
        expect(clear.single.why, const GiftsDone(1));
        expect(
          clear.single.oncePerSession,
          isFalse,
          reason: 'again when more get opened',
        );
        // From VIP 12 the game opens all in one request
        List<AutoAction?> withVip(int level) => gifts(
          listed.apply(
            ItemQuantityChanged(1, 0, vipPointsTotal: 0, vipLevel: level),
          ),
        );
        expect(withVip(11), [
          const OpenGiftAction(1),
          const OpenGiftAction(3),
          const DeleteGiftsAction(),
        ]);
        expect(withVip(12), [
          const OpenAllGiftsAction(),
          const DeleteGiftsAction(),
        ]);
        final nothingOpened = guild.apply(
          GuildGiftsLoaded([box(1, GuildGift.unopened)], firstPage: true),
        );
        expect(gifts(nothingOpened), [const OpenGiftAction(1)]);
        expect(
          gifts(
            listed,
            s: settings.withFlag(BoolSetting.openGuildGifts, false),
          ),
          isEmpty,
        );
        expect(gifts(const AccountState()), isEmpty, reason: 'no guild known');
      },
    );

    group('upgrade', () {
      const castle = 8;
      const mine = 2;
      const hammer = 1092;
      LevelCost cost(int seconds, {int food = 100}) => LevelCost(
        seconds: seconds,
        food: food,
        stone: 0,
        wood: 0,
        ore: 0,
        gold: 0,
      );
      final upgradeTables = GameTables(
        buildingLevels: {
          (castle, 21): BuildingLevel(cost: cost(9000), group: 0, power: 1),
          (mine, 11): BuildingLevel(cost: cost(600), group: 0, power: 1),
          (mine, 6): BuildingLevel(cost: cost(60), group: 0, power: 1),
          (4, 3): BuildingLevel(cost: cost(30), group: 9, power: 1),
        },
        buildingNeeds: const {
          9: [BuildingNeed(2, hammer, 1)],
        },
        resourceItems: const {1150: (0, 2000), 1009: (0, 30000)},
        storeItems: const [
          StoreItem(id: 160, item: hammer, count: 1, gems: 2000, coins: 0),
          StoreItem(id: 161, item: hammer, count: 5, gems: 9500, coins: 0),
        ],
      );
      const defaults = AccountSettings();
      final asked = defaults.withFlag(BoolSetting.autoUpgrade, true);

      AccountState town({
        int food = 1000,
        List<BuildQueue> queues = const [],
        Map<int, int>? bag,
        int? gems,
      }) {
        var s = const AccountState()
            .apply(
              ResourcesLoaded({
                ResourceKind.food: Resource(stock: food, perHour: 0),
              }),
            )
            .apply(
              const BuildingsLoaded([
                Building(x: 0, y: 0, buildId: castle, level: 20),
                Building(x: 1, y: 1, buildId: mine, level: 10),
                Building(x: 2, y: 2, buildId: mine, level: 5),
                Building(x: 3, y: 3, buildId: 4, level: 2),
              ]),
            );
        if (queues.isNotEmpty) s = s.apply(BuildQueuesLoaded(queues));
        if (bag != null) s = s.apply(BagPartLoaded(first: true, items: bag));
        if (gems != null) s = s.apply(GemsChanged(gems));
        return s;
      }

      List<Intent> plan(AccountState state, AccountSettings s) =>
          AutoPlanner.decide(
            state: state,
            settings: s,
            tables: upgradeTables,
            now: now,
          ).where((i) => i.key.startsWith('upgrade')).toList();

      BuildQueue busyAt(int x, int y, {DateTime? rentedUntil}) => BuildQueue(
        kind: BuildQueueKind.construct,
        x: x,
        y: y,
        buildId: castle,
        level: 21,
        endsAt: at(5000),
        rentedUntil: rentedUntil,
      );

      test('off unless asked', () {
        expect(defaults.flag(BoolSetting.autoUpgrade), isFalse);
        expect(plan(town(), defaults), isEmpty);
      });

      test(
        'castle busy: the shortest job, never a requirement not understood',
        () {
          final intents = plan(
            town(
              queues: [
                busyAt(0, 0),
                busyAt(9, 9, rentedUntil: at(1000 + 3600)),
              ],
            ),
            asked,
          );
          expect(intents, isEmpty, reason: 'both queues busy');
          final free = plan(
            town(queues: [busyAt(0, 0), BuildQueue.idle]),
            asked,
          );
          expect(free, isEmpty, reason: 'the rented queue is not rented');
          final rented = plan(
            town(
              queues: [busyAt(0, 0), BuildQueue.idle.withRent(at(1000 + 3600))],
            ),
            asked,
          );
          expect(
            rented.single.action,
            const UpgradeBuildingAction(x: 2, y: 2, buildId: mine, toLevel: 6),
          );
        },
      );

      group('gold hammer', () {
        final rentLong = [busyAt(0, 0), BuildQueue.idle.withRent(at(99999))];
        final gemsOn = asked.withFlag(BoolSetting.spendGems, true);

        List<Intent> buy(AccountState state, AccountSettings s) =>
            AutoPlanner.decide(
              state: state,
              settings: s,
              tables: upgradeTables,
              now: now,
            ).where((i) => i.action is BuyItemAction).toList();

        test('wholesale: packs enough for the target levels', () {
          final tables = GameTables(
            buildingLevels: {
              for (var level = 3; level <= 8; level++)
                (4, level): BuildingLevel(cost: cost(30), group: 9, power: 1),
            },
            buildingNeeds: upgradeTables.buildingNeeds,
            storeItems: upgradeTables.storeItems,
          );
          final state = town(queues: rentLong, bag: {}, gems: 50000);
          final target = gemsOn.withTargets(TargetSetting.buildings, {
            TargetKeys.cell(3, 3): 8,
          });
          final buy = AutoPlanner.decide(
            state: state,
            settings: target,
            tables: tables,
            now: now,
          ).where((i) => i.action is BuyItemAction).single;
          expect(
            buy.action,
            const BuyItemAction(
              storeId: 161,
              item: hammer,
              count: 5,
              price: 9500,
            ),
            reason: 'levels 3..8 need 6 hammers: a pack of 5 first',
          );
          expect((buy.why as MaterialShort).buying, 6);
        });

        test('gems off, hammer off or below the reserve: the next job', () {
          final state = town(queues: rentLong, bag: {}, gems: 5000);
          final mine6 = const UpgradeBuildingAction(
            x: 2,
            y: 2,
            buildId: mine,
            toLevel: 6,
          );
          for (final s in [
            asked,
            gemsOn.withFlag(BoolSetting.buyGoldHammer, false),
            gemsOn.withNumber(IntSetting.gemReserve, 3500),
          ]) {
            expect(buy(state, s), isEmpty);
            expect(plan(state, s).single.action, mine6);
          }
          expect(
            buy(town(queues: rentLong, bag: {}), gemsOn),
            isEmpty,
            reason: 'gems not read yet',
          );
        });
      });

      group('targets and order', () {
        UpgradeBuildingAction? next(AccountState state, AccountSettings s) =>
            plan(state, s).firstOrNull?.action as UpgradeBuildingAction?;

        test('a target per building; none = Cấp công trình tối đa', () {
          final capped = asked.withNumber(IntSetting.maxBuildLevel, 20);
          expect(next(town(), capped)?.buildId, mine, reason: 'castle at 20');
          final target = capped.withTargets(TargetSetting.buildings, {
            TargetKeys.cell(0, 0): 21,
          });
          expect(next(town(), target)?.buildId, castle);
          final none = asked
              .withNumber(IntSetting.maxBuildLevel, 1)
              .withTargets(TargetSetting.buildings, {
                TargetKeys.cell(1, 1): 10,
              });
          expect(next(town(), none), isNull, reason: 'mine (1, 1) at 10');
        });

        test('priority group, lowest level first', () {
          final mines = asked.withNumber(
            IntSetting.buildPriority,
            BuildPriority.resourceNoManor.index,
          );
          expect(
            next(town(), mines),
            const UpgradeBuildingAction(x: 2, y: 2, buildId: mine, toLevel: 6),
            reason: 'mines before the castle, the shorter one',
          );
          expect(
            next(town(), mines.withFlag(BoolSetting.buildLowestFirst, true)),
            const UpgradeBuildingAction(x: 2, y: 2, buildId: mine, toLevel: 6),
          );
          final none = asked.withNumber(
            IntSetting.buildPriority,
            BuildPriority.none.index,
          );
          expect(next(town(), none)?.buildId, mine, reason: 'shortest job');
        });

        test('a typed target goes before a shorter untyped job', () {
          final none = asked.withNumber(
            IntSetting.buildPriority,
            BuildPriority.none.index,
          );
          expect(next(town(), none)?.buildId, mine, reason: 'shortest job');
          final typed = none.withTargets(TargetSetting.buildings, {
            TargetKeys.cell(0, 0): 21,
          });
          expect(next(town(), typed)?.buildId, castle);
        });

        test('strict: a typed target short of food holds the queue', () {
          final typed = asked
              .withFlag(BoolSetting.useBagResources, false)
              .withFlag(BoolSetting.strictPriority, true)
              .withNumber(IntSetting.buildPriority, BuildPriority.none.index)
              .withTargets(TargetSetting.buildings, {
                TargetKeys.cell(0, 0): 21,
              });
          final dearCastle = GameTables(
            buildingLevels: {
              (castle, 21): BuildingLevel(
                cost: cost(9000, food: 500),
                group: 0,
                power: 1,
              ),
              (mine, 6): BuildingLevel(
                cost: cost(60, food: 50),
                group: 0,
                power: 1,
              ),
            },
          );
          List<Intent> upgrades(AccountSettings s) => AutoPlanner.decide(
            state: town(food: 100),
            settings: s,
            tables: dearCastle,
            now: now,
          ).where((i) => i.key.startsWith('upgrade')).toList();
          expect(
            upgrades(typed.withFlag(BoolSetting.strictPriority, false)),
            hasLength(1),
            reason: 'not strict: the mine goes up meanwhile',
          );
          expect(upgrades(typed), isEmpty, reason: 'strict: wait for it');
        });

        test('strict: a priority building short of food holds the queue', () {
          final cheapMine = GameTables(
            buildingLevels: {
              (castle, 21): BuildingLevel(cost: cost(9000), group: 0, power: 1),
              (mine, 6): BuildingLevel(
                cost: cost(60, food: 50),
                group: 0,
                power: 1,
              ),
            },
          );
          final state = town(food: 60).apply(
            const BuildingsLoaded([
              Building(x: 0, y: 0, buildId: castle, level: 20),
              Building(x: 2, y: 2, buildId: mine, level: 5),
            ]),
          );
          final noBag = asked.withFlag(BoolSetting.useBagResources, false);
          List<Intent> upgrades(AccountSettings s) => AutoPlanner.decide(
            state: state,
            settings: s,
            tables: cheapMine,
            now: now,
          ).where((i) => i.key.startsWith('upgrade')).toList();
          expect(
            upgrades(noBag).single.action,
            const UpgradeBuildingAction(x: 2, y: 2, buildId: mine, toLevel: 6),
            reason: 'the castle is short: the mine goes up',
          );
          expect(
            upgrades(noBag.withFlag(BoolSetting.strictPriority, true)),
            isEmpty,
            reason: 'strict: wait for the castle',
          );
        });
      });

      test('the rent must outlast the base time; not enough food: nothing', () {
        final short = plan(
          town(queues: [busyAt(0, 0), BuildQueue.idle.withRent(at(1030))]),
          asked,
        );
        expect(short, isEmpty);
        expect(plan(town(food: 50), asked), isEmpty);
      });
    });

    test('bag: VIP points by default, chests only when asked', () {
      final bag = ready(bag: const {1043: 4, 2032: 3, 2999: 1});
      expect(decide(bag).map((i) => i.action), [const UseItemAction(1043, 4)]);
      final chests = settings.withFlag(BoolSetting.openChests, true);
      expect(decide(bag, s: chests).map((i) => i.action), [
        const UseItemAction(1043, 4),
        const UseItemAction(2032, 3),
      ]);
    });
  });
}
