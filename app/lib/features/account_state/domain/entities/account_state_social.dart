part of 'account_state.dart';

extension on AccountState {
  AccountState _social(SocialChange change) => switch (change) {
    EnergyHunted(:final points, :final at, :final march, :final heroes) =>
      _copy(
        energy: switch (energy) {
          final e? => Energy(
            points: points,
            recoveredAt: at,
            msPerPoint: e.msPerPoint,
          ),
          null => null,
        },
        map: map
            .copyWith(
              marches: march == null
                  ? null
                  : [
                      for (final m in map.marches ?? const <March>[])
                        if (m.slot != march.slot) m,
                      march,
                    ],
              huntHeroes: heroes.isEmpty ? null : heroes,
            )
            .withTrip(march == null ? null : _trip(march)),
        realm: march != null && march.isInRealm
            ? realm.copyWith(lastHitAt: at)
            : null,
      ),
    MoonstoneLoaded(:final stock, :final perHour, :final gear) => _copy(
      other: other.withMoonstone(stock, perHour, gear),
    ),
    ManaLoaded(:final stock, :final perHour, :final core, :final steel) =>
      _copy(other: other.withMana(stock, perHour, core, steel)),
    ShieldLogLoaded(:final entries, :final running) => _copy(
      shieldLog: entries,
      buffs: [
        for (final buff in buffs)
          if (buff.kind != BuffKind.shield) buff,
        ?running,
      ],
    ),
    MapTilesReceived(
      :final tiles,
      :final updates,
      wholeZones: final zones,
      :final lines,
      :final linesGone,
      :final health,
      deletedPoints: final gone,
    ) =>
      _copy(
        map: map.copyWith(
          lines: AccountState._lines(map.lines, lines, linesGone),
          scannedZones: zones.isEmpty
              ? map.scannedZones
              : {...map.scannedZones, ...zones},
          tiles: {
            for (final MapEntry(:key, :value) in map.tiles.entries)
              if (!zones.contains(key.$1) && !gone.contains(key)) key: value,
            for (final t in tiles) (t.zone, t.point): t,
            for (final u in updates)
              if (map.tiles[(u.zone, u.point)] case final known?)
                (u.zone, u.point): known.withGather(u),
            for (final (zone, point, percent) in health)
              if (map.tiles[(zone, point)] case final known?
                  when !gone.contains((zone, point)))
                (zone, point): known.withHealth(percent),
          },
        ),
      ),
    CastleAttacked(:final castle, :final injured, :final stocks, :final food) =>
      _copy(
        map: map.copyWith(attacks: map.attacks + 1),
        army: army.copyWith(
          soldiers: castle,
          hospital: army.hospital?.withInjured(injured),
        ),
        resources: {..._withStocks(stocks), ResourceKind.food: food},
      ),
    NoticeReceived(:final notice) => _copy(
      bag: _gain(change.items),
      social: social.copyWith(
        noticesReceived: [
          notice,
          for (final n in social.noticesReceived)
            if (n.id != notice.id) n,
        ],
      ),
    ),
    GuildIdLoaded(:final id, :final coins) => _copy(
      social: social.copyWith(guildId: id, guildCoins: coins),
    ),
    GuildMainLoaded(:final guild) => _copy(
      social: social.copyWith(guild: guild),
    ),
    GuildMembersLoaded(:final members) => _copy(
      social: social.copyWith(members: members),
    ),
    GuildHelpsLoaded(:final helps) => _copy(
      social: social.copyWith(helps: helps),
    ),
    GuildHelpAdded(:final help) => _copy(
      social: social.copyWith(
        helps: [
          for (final h in social.helps ?? const <HelpRequest>[])
            if (h.serial != help.serial) h,
          help,
        ],
      ),
    ),
    GuildHelped(:final serials, :final coinsToday, :final coins) => _copy(
      social: social.copyWith(
        helps: [
          for (final h in social.helps ?? const <HelpRequest>[])
            if (!serials.contains(h.serial)) h,
        ],
        helpCoinsToday: coinsToday,
        helpBarFull: serials.isEmpty,
        guildCoins: coins,
      ),
    ),
    GuildHelpProgress(:final serial, :final helped) => _copy(
      social: social.copyWith(
        helps: [
          for (final h in social.helps ?? const <HelpRequest>[])
            if (h.serial != serial)
              h
            else if (helped < h.helpMax)
              h.withHelped(helped),
        ],
      ),
    ),
    GuildHelpGone(:final serial) => _copy(
      social: social.copyWith(
        helps: [
          for (final h in social.helps ?? const <HelpRequest>[])
            if (h.serial != serial) h,
        ],
      ),
    ),
    GuildGiftsLoaded(:final gifts, :final firstPage) => _copy(
      social: social.copyWith(
        gifts: AccountState._newestFirst([
          if (!firstPage) ...?social.gifts,
          ...gifts,
        ]),
      ),
    ),
    // Like the game: no list yet, no box
    GuildGiftAdded(:final gift, :final dropSerial) => switch (social.gifts) {
      null => this,
      final gifts => _copy(
        social: social.copyWith(
          gifts: AccountState._newestFirst([
            for (final g in gifts)
              if (g.serial != gift.serial && g.serial != dropSerial) g,
            gift,
          ]),
        ),
      ),
    },
    GuildGiftsDeleted(:final serials) => _copy(
      social: social.copyWith(
        gifts: [
          for (final g in social.gifts ?? const <GuildGift>[])
            if (!serials.contains(g.serial)) g,
        ],
      ),
    ),
    GuildGiftsOpened(:final gifts, :final gems, :final coins) => _copy(
      bag: _gain(change.items),
      gems: gems,
      social: social.copyWith(
        guildCoins: coins,
        gifts: AccountState._newestFirst([
          for (final g in social.gifts ?? const <GuildGift>[])
            if (!gifts.any((o) => o.serial == g.serial)) g,
          ...gifts,
        ]),
      ),
    ),
    CryptLoaded(:final crypt) => _copy(social: social.copyWith(crypt: crypt)),
    CryptStarted(:final crypt, :final gems) => _copy(
      gems: gems,
      social: social.copyWith(crypt: crypt),
    ),
    CryptCollected(:final gems) => _copy(
      gems: gems,
      social: social.copyWith(
        crypt: const Crypt(gems: 0, depositedAt: null, kind: 0),
      ),
    ),
  };
}
