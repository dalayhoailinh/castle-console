part of 'account_state.dart';

extension on AccountState {
  int? _gemsPlus(int more) => switch (gems) {
    final had? => had + more,
    null => null,
  };

  AccountState _quests(QuestChange change) => switch (change) {
    TimedQuestsLoaded(:final list) => _copy(quests: quests.withTimed(list)),
    TimedQuestStarted(:final kind, :final index, :final endsAt) => _timed(
      kind,
      (l) => l.withQuest(index, TimedQuest.running, endsAt: endsAt),
    ),
    TimedQuestCollected(:final kind, :final index, :final stocks) => _timed(
      kind,
      (l) => l.withQuest(index, TimedQuest.collected),
    )._copy(resources: _withStocks(stocks)),
    TimedQuestsCollected(:final kind) => _timed(
      kind,
      (l) => TimedQuests(
        kind: l.kind,
        refreshAt: l.refreshAt,
        quests: [for (final q in l.quests) q.withState(TimedQuest.collected)],
      ),
    ),
    VipQuestLoaded(:final vip) => _copy(quests: quests.copyWith(vip: vip)),
    HeroGearWorn(:final hero, :final mask, :final items) => _copy(
      heroes: _withHero(hero, (h) => h.copyWith(equipMask: mask)),
      bag: bag == null ? null : {...bag!, ...items},
    ),
    HeroQueueStarted(:final star, :final hero, :final begin, :final seconds) =>
      _copy(
        heroQueues: switch (HeroQueue(
          hero: hero,
          begin: begin,
          seconds: seconds,
        )) {
          final q when star => (heroQueues ?? const HeroQueues()).withStar(q),
          final q => (heroQueues ?? const HeroQueues()).withRank(q),
        },
        bag: bag == null ? null : {...bag!, ...change.items},
      ),
    HeroRanked(:final hero, :final rank, :final mask) => _copy(
      heroes: _withHero(
        hero,
        (h) => h.copyWith(enhance: rank, equipMask: mask),
      ),
      heroQueues: (heroQueues ?? const HeroQueues()).withRank(null),
    ),
    HeroStarred(:final hero, :final star, :final items) => _copy(
      heroes: _withHero(hero, (h) => h.copyWith(star: star)),
      heroQueues: (heroQueues ?? const HeroQueues()).withStar(null),
      bag: bag == null ? null : {...bag!, ...items},
    ),
    ArenaLoaded(:final arena) => _copy(arena: arena),
    ArenaTargetsLoaded(:final targets, :final refreshed) => _copy(
      arena: arena?.copyWith(
        targets: targets,
        refreshed: refreshed,
        opened: refreshed || (arena?.opened ?? false),
      ),
    ),
    ArenaFought(:final stars, :final place, :final foughtToday, :final at) =>
      _copy(
        arena: arena?.copyWith(
          place: place,
          foughtToday: foughtToday,
          lastFight: at,
          lost: stars == 0,
          refreshed: false,
        ),
      ),
    ArenaRefused() => this,
    ArenaDefenseSet(:final heroes) => _copy(
      arena: arena?.copyWith(defense: heroes),
    ),
    ArenaPrizeTaken(:final gems) => _copy(
      gems: gems,
      arena: arena?.copyWith(gems: 0),
    ),
    HeroGachaLoaded(:final gacha, :final drawn) => _copy(
      heroGacha: gacha,
      bag: bag == null
          ? null
          : {
              ...bag!,
              for (final MapEntry(key: item, value: count) in drawn.entries)
                item: (bag![item] ?? 0) + count,
            },
    ),
    HeroCreated(:final hero, :final items) => _copy(
      heroes: [
        for (final h in heroes ?? const <OwnedHero>[])
          if (h.heroId != hero.heroId) h,
        hero,
      ],
      bag: bag == null ? null : {...bag!, ...items},
    ),
    StageSwept(:final drops) => _copy(
      lordLevel: change.lordLevel,
      stamina: change.stamina,
      heroStages: heroStages?.swept(
        mode: change.mode,
        point: change.point,
        runs: change.runs,
        stamina: change.stamina,
        staminaAt: change.staminaAt,
      ),
      bag: bag == null
          ? null
          : {
              ...bag!,
              for (final MapEntry(key: item, value: count) in drops.entries)
                item: (bag![item] ?? 0) + count,
            },
    ),
    StageFought() => _copy(
      lordLevel: change.lordLevel,
      stamina: change.stamina,
      heroStages: heroStages?.fought(
        stars: change.stars,
        mode: change.mode,
        record: change.record,
        stamina: change.stamina,
        staminaAt: change.staminaAt,
      ),
    ),
    ItemsCounted(:final items) => _copy(
      bag: bag == null ? null : {...bag!, ...items},
    ),
    ItemBought(:final item, :final count, :final gems, :final guildCoins) =>
      _copy(
        bag: bag == null ? null : {...bag!, item: count},
        gems: gems ?? this.gems,
        social: guildCoins == null
            ? null
            : social.copyWith(guildCoins: guildCoins),
      ),
    MailsMarkedRead(:final ids) => _copy(
      social: social.copyWith(
        mails: [
          for (final m in social.mails ?? const <MailMeta>[])
            ids.contains(m.id) ? MailMeta(id: m.id, isRead: true) : m,
        ],
      ),
    ),
    LabyrinthPlayed() => _copy(
      gems: _gemsPlus(change.gems),
      bag: switch (bag) {
        final had? when change.item != 0 && change.gems == 0 => {
          ...had,
          change.item: (had[change.item] ?? 0) + change.count,
        },
        _ => null,
      },
      quests: switch (quests.plays) {
        null => null,
        final plays => quests.copyWith(
          plays: plays.copyWith(
            labyrinth: change.state,
            blessed: {...plays.blessed, change.mode: change.blessed},
            labyrinthRuns: plays.labyrinthRuns + 1,
          ),
        ),
      },
    ),
    LabyrinthBoardLoaded(:final blessed) => switch (quests.plays) {
      null => this,
      final plays => _copy(
        quests: quests.copyWith(
          plays: plays.copyWith(labyrinthBoard: true, blessed: blessed),
        ),
      ),
    },
    TycoonChestOpened(:final chest, :final gems) => _copy(
      gems: _gemsPlus(gems),
      quests: switch (quests.plays) {
        null => null,
        final plays => quests.copyWith(
          plays: plays.copyWith(
            tycoonChests: [
              for (final c in plays.tycoonChests)
                if (c != chest) c,
            ],
          ),
        ),
      },
    ),
    TycoonBoardLoaded(:final chests) => switch (quests.plays) {
      null => this,
      final plays => _copy(
        quests: quests.copyWith(
          plays: plays.copyWith(tycoonBoard: true, tycoonChests: chests),
        ),
      ),
    },
    TycoonPlayed(:final chests) => switch (quests.plays) {
      null => this,
      final plays => _copy(
        quests: quests.copyWith(
          plays: plays.copyWith(tycoonUsed: true, tycoonChests: chests),
        ),
      ),
    },
    DailyReset() => _copy(
      arena: arena?.copyWith(foughtToday: 0),
      social: social.copyWith(helpBarFull: false),
      quests: switch (quests.plays) {
        null => null,
        final plays => quests.copyWith(
          plays: plays.copyWith(
            labyrinth: 0,
            tycoonUsed: false,
            tycoonBoard: false,
            labyrinthBoard: false,
            day: plays.gameDaysSinceLogin + 1,
          ),
        ),
      },
    ),
    SignInLoaded(:final signIn) => _copy(
      quests: quests.copyWith(
        signIn: SignIn(
          total: signIn.total,
          lastAt: signIn.lastAt,
          endsAt: signIn.endsAt ?? quests.signIn?.endsAt,
        ),
      ),
    ),
    MysteryBoxLoaded(:final box, :final items) => _copy(
      quests: quests.copyWith(mysteryBox: box),
      gems: switch (gems) {
        final had? => had + change.gems,
        null => null,
      },
      bag: _gain(items),
    ),
    DailyQuestsLoaded(:final daily) => _copy(
      quests: quests.copyWith(daily: daily),
    ),
    DailyQuestProgress(:final id, :final progress) => switch (quests.daily) {
      null => this,
      final daily => _copy(
        quests: quests.copyWith(daily: daily.withProgress(id, progress)),
      ),
    },
    DailyPointsCollected(:final points, :final stocks) =>
      switch (quests.daily) {
        null => _copy(resources: _withStocks(stocks)),
        final daily => _copy(
          quests: quests.copyWith(daily: daily.collect(points)),
          resources: _withStocks(stocks),
        ),
      },
    HeroExpPoolChanged(:final pool) => _copy(heroExpPool: pool),
    HeroLevelled(:final hero, :final level, :final exp, :final pool) => _copy(
      heroes: _withHero(hero, (h) => h.copyWith(level: level, exp: exp)),
      heroExpPool: pool,
    ),
    GearWornLoaded(:final worn) => _copy(gear: gear.copyWith(worn: worn)),
    GearOwnedLoaded(:final first, :final pieces) => _copy(
      gear: gear.copyWith(
        owned: {if (!first) ...gear.owned, for (final p in pieces) p.serial: p},
      ),
    ),
    GearSwapped(:final slot, :final serial) => switch (gear.worn) {
      final worn? when slot < worn.length => _copy(
        gear: gear.copyWith(
          worn: [
            for (var i = 0; i < worn.length; i++)
              i == slot ? gear.owned[serial] : worn[i],
          ],
        ),
      ),
      _ => this,
    },
  };
}
