import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:app/features/account_state/domain/entities/hero_stages.dart';
import 'package:app/features/stage_fight/domain/campaign.dart';
import 'package:app/features/stage_fight/domain/entities/fight.dart';
import 'package:app/features/stage_fight/domain/hero_ladder.dart';
import 'package:app/features/stage_fight/domain/stage_search.dart';
import 'package:flutter_test/flutter_test.dart';

const knight = 1;
const archer = 2;
const monk = 3;
const knightMedal = 901;
const monkMedal = 902;

HeroStage stage(
  int mode,
  int point, {
  List<int> items = const [],
  int medal = 0,
  int exp = 0,
  int enemy = 0,
}) => HeroStage(
  mode: mode,
  point: point,
  chapter: 1,
  index: point,
  starred: true,
  stamina: mode == HeroStages.eliteMode ? 12 : 6,
  medal: medal,
  items: items,
  name: 'Ải $point',
  exp: exp,
  enemyLevel: enemy,
);

GameTables tablesWith({
  Map<int, List<(int, int)>> recipes = const {},
  int enemyAt9 = 0,
}) => GameTables(
  heroStages: {
    (1, 3): stage(1, 3, items: [103, 104, 301], exp: 60),
    (1, 6): stage(1, 6, exp: 120),
    (1, 9): stage(1, 9, enemy: enemyAt9),
    (1, 12): stage(1, 12, items: [201]),
    (2, 1): stage(2, 1, medal: knightMedal),
    (2, 2): stage(2, 2, medal: monkMedal),
    (2, 3): stage(2, 3),
    (2, 4): stage(2, 4),
  },
  heroMedals: const {knightMedal: knight, monkMedal: monk},
  heroGear: const {
    (knight, 1): [101, 102, 103, 104, 105, 106],
    (knight, 2): [201, 202, 203, 204, 205, 206],
    (archer, 1): [101, 102, 103, 104, 105, 106],
  },
  heroGearLevels: const {104: 15, 105: 30},
  heroLevels: {for (var l = 1; l < 60; l++) l: 100},
  gearRecipes: recipes,
  vipEliteRuns: const {1: 8, 10: HeroLadder.noLimit},
);

final tables = tablesWith();

AccountState account({
  Map<int, int> bag = const {106: 1},
  int pool = 0,
  int vip = 10,
  List<OwnedHero>? heroes,
}) => const AccountState()
    .apply(BagPartLoaded(first: true, items: bag))
    .apply(
      HeroesPartLoaded(
        first: true,
        heroes:
            heroes ??
            const [
              OwnedHero(
                heroId: knight,
                level: 10,
                exp: 0,
                enhance: 1,
                star: 1,
                equipMask: 3,
                skills: [],
              ),
              OwnedHero(
                heroId: archer,
                level: 20,
                exp: 0,
                enhance: 1,
                star: 2,
                equipMask: 63,
                skills: [],
              ),
            ],
      ),
    )
    .apply(
      RoleLoaded(
        gems: 0,
        stamina: 100,
        lordLevel: 20,
        vipLevel: vip,
        heroExpPool: pool,
        stages: HeroStages(
          normalStars: [3, 3, for (var i = 2; i < 48; i++) 0],
          eliteStars: [3, 3, for (var i = 2; i < 48; i++) 0],
          normalReached: 6,
          eliteReached: 2,
          stamina: 100,
          staminaAt: DateTime(2026, 12, 17),
        ),
      ),
    );

void main() {
  group('rungs', () {
    final rungs = HeroLadder.rungs(account(), tables);

    test('rung 0 keeps the heroes as they are', () {
      expect(rungs[0][knight], const HeroForm(10, 1, 1, 3));
    });

    test('rung 1 raises every hero to the lord level', () {
      expect(rungs[1][knight]!.level, 20);
      expect(rungs[1][archer]!.level, 20);
    });

    test('rung 2 wears bag, dropped and level-allowed gear only', () {
      expect(rungs[2][knight], const HeroForm(20, 1, 1, 47));
    });

    test('rung 2 ranks a full hero up', () {
      expect(rungs[2][archer]!.rank, 1, reason: 'archer has no rank 2 gear');
      final full = HeroLadder.rungs(
        account(
          bag: const {105: 1, 106: 1},
          heroes: const [
            OwnedHero(
              heroId: knight,
              level: 30,
              exp: 0,
              enhance: 1,
              star: 1,
              equipMask: 3,
              skills: [],
            ),
          ],
        ),
        tables,
      );
      expect(full[2][knight], const HeroForm(30, 2, 1, 0), reason: 'no 201');
    });

    test('rung 3 leaves a kept hero at its star', () {
      final kept = HeroLadder.rungs(account(), tables, keepStars: {knight});
      expect(kept[3][knight]!.star, 1);
      expect(kept[3][knight]!.level, 20, reason: 'still levels');
    });

    test('rung 3 adds a star only where the medal drops', () {
      expect(rungs[3][knight]!.star, 2);
      expect(rungs[3][archer]!.star, 2, reason: 'archer had 2, no medal');
    });

    test('rung 4 hires a hero whose medal drops', () {
      expect(rungs[3].containsKey(monk), isFalse);
      expect(rungs[4][monk], const HeroForm(20, 1, 1, 0));
    });
  });

  group('price', () {
    test('level, gear and star in STA days', () {
      final rungs = HeroLadder.rungs(account(), tables);
      final price = HeroLadder.price([knight], rungs[3], account(), tables)!;
      const level = 1000 / 120 * 6;
      const gear = 2 / 0.27 * 6;
      const star = 20 / 0.35 * 12;
      expect(price.days, closeTo((level + gear + star) / 240, 0.01));
      expect(
        [for (final s in price.steps) s.kind],
        [UpgradeKind.level, UpgradeKind.gear, UpgradeKind.star],
      );
    });

    test('the EXP pool pays first', () {
      final rungs = HeroLadder.rungs(account(), tables);
      final full = HeroLadder.price([knight], rungs[1], account(), tables)!;
      final less = HeroLadder.price(
        [knight],
        rungs[1],
        account(pool: 400),
        tables,
      )!;
      expect(full.days * 240, closeTo(50, 0.01));
      expect(less.days * 240, closeTo(30, 0.01));
    });

    test('elite runs a day bound the days at low VIP', () {
      final rungs = HeroLadder.rungs(account(), tables);
      final low = account(vip: 1);
      final price = HeroLadder.price([knight], rungs[3], low, tables)!;
      expect(price.days, closeTo(20 / 0.35 / 8, 0.01));
    });

    test('a hired hero pays its first 10 medals', () {
      final rungs = HeroLadder.rungs(account(), tables);
      final price = HeroLadder.price([monk], rungs[4], account(), tables)!;
      expect(price.steps.first.kind, UpgradeKind.hire);
      expect(price.steps.first.cost, (10 / 0.35 * 12).round());
    });

    test('crafted gear costs its parts', () {
      final crafty = tablesWith(
        recipes: const {
          105: [(301, 2)],
        },
      );
      final owner = account(
        bag: const {106: 1},
        heroes: const [
          OwnedHero(
            heroId: knight,
            level: 30,
            exp: 0,
            enhance: 1,
            star: 1,
            equipMask: 15,
            skills: [],
          ),
        ],
      );
      final rungs = HeroLadder.rungs(owner, crafty);
      expect(rungs[2][knight]!.rank, 2, reason: '105 crafted, 106 in bag');
      final price = HeroLadder.price([knight], rungs[2], owner, crafty)!;
      expect(price.days * 240, closeTo(2 / 0.27 * 6, 0.01));
    });

    test('a hero not in the forms has no price', () {
      expect(HeroLadder.price([monk], const {}, account(), tables), isNull);
    });
  });

  test('one level up changes the roster key', () {
    final a = Campaign.rosterOf(account());
    final b = Campaign.rosterOf(
      account(
        heroes: const [
          OwnedHero(
            heroId: knight,
            level: 11,
            exp: 0,
            enhance: 1,
            star: 1,
            equipMask: 3,
            skills: [],
          ),
          OwnedHero(
            heroId: archer,
            level: 20,
            exp: 0,
            enhance: 1,
            star: 2,
            equipMask: 63,
            skills: [],
          ),
        ],
      ),
    );
    expect(a, isNot(b));
  });

  group('stages ahead', () {
    List<(int, int)> keys(List<HeroStage> stages) => [
      for (final s in stages) (s.mode, s.point),
    ];

    test('the wall of a mode stops it', () {
      final ahead = HeroLadder.ahead(account(), tables, {2: 3});
      expect(keys(ahead), [(1, 9), (1, 12)]);
    });

    test('elite p needs normal 3p before the normal wall', () {
      final ahead = HeroLadder.ahead(account(), tables, {1: 12});
      expect(keys(ahead), [(1, 9), (2, 3)]);
    });

    test('a stage past the lord level walls its mode', () {
      const most = 20 + HeroLadder.maxEnemyLevelsOverLord;
      final open = tablesWith(enemyAt9: most);
      expect(HeroLadder.ahead(account(), open, const {}), isNotEmpty);
      final walled = tablesWith(enemyAt9: most + 1);
      expect(HeroLadder.ahead(account(), walled, const {}), isEmpty);
    });

    test('gear from a stage ahead costs the way there', () {
      final owner = account(
        heroes: const [
          OwnedHero(
            heroId: knight,
            level: 30,
            exp: 0,
            enhance: 1,
            star: 1,
            equipMask: 63,
            skills: [],
          ),
        ],
      );
      final ahead = HeroLadder.ahead(owner, tables, {2: 3});
      expect(HeroLadder.rungs(owner, tables)[2][knight]!.mask, 0);
      final rung = HeroLadder.rungs(owner, tables, ahead: ahead)[2];
      expect(rung[knight], const HeroForm(30, 2, 1, 1));
      final price = HeroLadder.price(
        [knight],
        rung,
        owner,
        tables,
        ahead: ahead,
      )!;
      expect(keys(price.stagesToPassFirst), [(1, 9), (1, 12)]);
      expect(price.days * 240, closeTo(1 / 0.27 * 6 + 6 + 6, 0.01));
      expect(HeroLadder.price([knight], rung, owner, tables), isNull);
    });
  });

  group('without', () {
    final now = HeroLadder.owned(account());
    final top = HeroLadder.rungs(account(), tables)[3];

    test('drops the star back to the owned one', () {
      final less = HeroLadder.without(knight, HeroPart.star, top, now, tables)!;
      expect(less[knight]!.star, 1);
      expect(less[knight]!.mask, 47);
    });

    test('keeps the level while worn gear needs it', () {
      expect(
        HeroLadder.without(knight, HeroPart.level, top, now, tables),
        isNull,
      );
      final bare = HeroLadder.without(knight, HeroPart.gear, top, now, tables)!;
      final low = HeroLadder.without(
        knight,
        HeroPart.level,
        bare,
        now,
        tables,
      )!;
      expect(low[knight], const HeroForm(10, 1, 2, 3));
    });

    test('nothing to drop gives null', () {
      expect(
        HeroLadder.without(archer, HeroPart.star, top, now, tables),
        isNull,
      );
    });
  });
}
