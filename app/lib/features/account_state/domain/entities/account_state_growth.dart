part of 'account_state.dart';

extension on AccountState {
  AccountState _growth(GrowthChange change) => switch (change) {
    FamiliarPromotionLoaded(:final promotion, :final items) => _copy(
      familiars: familiars.withPromotion(promotion),
      bag: bag == null ? null : {...bag!, ...items},
    ),
    FamiliarPromoted(:final familiar, :final stage, :final items) => _copy(
      familiars: familiars
          .copyWith(
            list: [
              for (final f in familiars.list ?? const <Familiar>[])
                f.id == familiar
                    ? Familiar(
                        id: f.id,
                        level: f.level,
                        exp: f.exp,
                        stage: stage,
                        skillLevels: f.skillLevels,
                      )
                    : f,
            ],
          )
          .withPromotion(null),
      bag: bag == null ? null : {...bag!, ...items},
    ),
    FamiliarCooldownsLoaded(:final cooldowns) => _copy(
      familiars: familiars.copyWith(cooldowns: cooldowns),
    ),
    FamiliarSkillUsed(:final skill, :final readyAt, :final items) => _copy(
      familiars: familiars.copyWith(
        cooldowns: {...?familiars.cooldowns, skill: readyAt},
      ),
      bag: bag == null ? null : {...bag!, ...items},
    ),
    SanctuaryLoaded(:final instant, :final divine, :final power) => _copy(
      army: army.copyWith(
        sanctuary: (army.sanctuary ?? const Sanctuary()).copyWith(
          instant: instant,
          divine: divine,
          power: power,
        ),
      ),
    ),
    SanctuaryPowerChanged(:final power) => _copy(
      army: army.copyWith(
        sanctuary: (army.sanctuary ?? const Sanctuary()).copyWith(power: power),
      ),
    ),
    SanctuaryRisen(:final soldiers, :final paid) => _copy(
      army: army.copyWith(
        soldiers: soldiers,
        sanctuary: paid
            ? army.sanctuary?.risen(army.soldiers ?? soldiers, soldiers)
            : army.sanctuary?.copyWith(instant: const {}),
      ),
    ),
    AidSeen(:final waiting) => _copy(army: army.copyWith(aidWaiting: waiting)),
    AidTaken(:final stocks) => _copy(
      army: army.copyWith(aidWaiting: false),
      resources: _withStocks(stocks),
    ),
    TrainingLoaded(:final training) => _copy(
      army: army.copyWith(training: training),
    ),
    TrainingStarted(:final training, :final stocks) => _copy(
      army: army.copyWith(training: training),
      resources: _withStocks(stocks),
    ),
    SoldiersAdded(:final kind, :final tier, :final quantity, :final food) =>
      _copy(
        army: army.copyWith(
          soldiers: army.soldiers == null
              ? null
              : {
                  ...army.soldiers!,
                  (kind, tier): (army.soldiers![(kind, tier)] ?? 0) + quantity,
                },
          training: Training(kind: kind, tier: tier, quantity: 0),
        ),
        resources: {...resources, ResourceKind.food: food},
      ),
    HospitalLoaded(:final hospital) => _copy(
      army: army.copyWith(hospital: hospital),
    ),
    InjuredChanged(:final injured) => _copy(
      army: army.copyWith(hospital: army.hospital?.withInjured(injured)),
    ),
    HealingStarted(:final healing, :final endsAt) => _copy(
      army: army.copyWith(
        hospital: army.hospital?.withHealing(healing, endsAt),
      ),
    ),
    HealingDone(:final soldiers) => _copy(
      army: army.copyWith(
        soldiers: soldiers,
        hospital: army.hospital?.healed(),
      ),
    ),
    WallLoaded(:final wall) => _copy(army: army.copyWith(wall: wall)),
    TrapsLoaded(:final traps) => _copy(army: army.copyWith(traps: traps)),
    TrapRepairLoaded(:final damaged, :final repairing) => _copy(
      army: army.copyWith(trapsDamaged: damaged, trapsRepairing: repairing),
    ),
    ShelterLoaded(:final troops) => _copy(
      army: army.copyWith(sheltered: troops),
    ),
    ResearchLoaded(:final research) => _copy(research: research),
    FamiliarsLoaded(:final list) => _copy(
      familiars: familiars.copyWith(list: list),
    ),
    FamiliarTrainingLoaded(:final training) => _copy(
      familiars: familiars.copyWith(
        training: training,
        clearTraining: training == null,
      ),
    ),
    FamiliarTrained() => _copy(
      familiars: familiars.copyWith(clearTraining: true),
    ),
    PactCraftLoaded(:final craft, :final stocks) => _copy(
      familiars: familiars.withCraft(craft),
      resources: stocks.isEmpty ? null : _withStocks(stocks),
    ),
    PactCrafted(:final item, :final quantity) => _copy(
      familiars: familiars.withCraft(null),
      bag: bag == null ? null : {...bag!, item: quantity},
    ),
    FestBoardLoaded(:final turns, :final error, :final cells) => _copy(
      quests: quests.copyWith(
        fest: (quests.fest ?? const GuildFest()).withBoard(turns, error, cells),
      ),
    ),
    FestMissionLoaded() => _copy(
      quests: quests.copyWith(
        fest: (quests.fest ?? const GuildFest()).withMission(
          turns: change.turns,
          current: change.current,
          pos: change.pos,
          kind: change.kind,
          progress: change.progress,
          endsAt: change.endsAt,
          solos: change.solos,
        ),
      ),
    ),
    FestProgressed(:final progress) => switch (quests.fest) {
      null => this,
      final fest => _copy(
        quests: quests.copyWith(
          fest: fest.withProgress(
            progress ?? fest.progress,
            done: progress == null,
          ),
        ),
      ),
    },
    FestFinished() => switch (quests.fest) {
      null => this,
      final fest => _copy(quests: quests.copyWith(fest: fest.finished())),
    },
    CargoTraded(:final status, :final pay, :final left) => _copy(
      bag: _gain({change.item: change.count}),
      quests: switch (quests.cargo) {
        null => null,
        final ship => quests.copyWith(cargo: ship.afterTrade(status)),
      },
      resources: pay == null || pay == ResourceKind.anima
          ? null
          : _withStocks({pay: left}),
    ),
    ResearchStarted(:final id, :final level, :final endsAt, :final stocks) =>
      switch (research) {
        null => _copy(resources: _withStocks(stocks)),
        final r => _copy(
          research: ResearchState(
            levels: r.levels,
            runningId: id,
            targetLevel: level,
            endsAt: endsAt,
          ),
          resources: _withStocks(stocks),
        ),
      },
    ResearchDone(:final id, :final level, :final items) => switch (research) {
      null => this,
      final r => _copy(
        research: ResearchState(
          levels: {...r.levels, id: level},
          runningId: r.runningId == id ? 0 : r.runningId,
          targetLevel: r.runningId == id ? 0 : r.targetLevel,
          endsAt: r.runningId == id ? null : r.endsAt,
        ),
        bag: bag == null || items.isEmpty ? bag : {...bag!, ...items},
      ),
    },
    TalentsLoaded(:final talents) => _copy(talents: talents),
  };
}
