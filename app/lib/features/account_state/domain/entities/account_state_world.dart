part of 'account_state.dart';

extension on AccountState {
  AccountState _world(WorldChange change) => switch (change) {
    HeroesPartLoaded(:final first, :final heroes) => _copy(
      heroes: [if (!first) ...this.heroes ?? const <OwnedHero>[], ...heroes],
    ),
    DefendersLoaded(:final heroIds) => _copy(defenders: heroIds),
    MarchesLoaded(:final marches, :final slots) => _copy(
      map: map.copyWith(marches: marches, marchSlots: slots).withLoads([
        for (final m in marches)
          if ((m.kind == March.gathering || m.kind == March.realmGathering) &&
              m.maxLoad > 0 &&
              m.soldiers.isNotEmpty)
            LoadSample(m.soldiers, m.maxLoad, fromMarchList: m.fromMarchList),
      ]),
    ),
    MarchStarted(:final march, :final sent) => _copy(
      map: map
          .copyWith(
            marches: [
              for (final m in map.marches ?? const <March>[])
                if (m.slot != march.slot) m,
              march,
            ],
          )
          .withTrip(_trip(march)),
      army: army.copyWith(soldiers: _without(sent)),
    ),
    MarchGathering(
      :final slot,
      :final kind,
      :final begin,
      :final endsAt,
      :final capacity,
    ) =>
      _march(
        slot,
        (m) => m.copyWith(
          kind: kind,
          begin: begin,
          endsAt: endsAt,
          capacity: capacity,
        ),
      )._sampled(slot),
    MarchTurned(:final slot, :final kind, :final begin, :final endsAt) =>
      _march(
        slot,
        (m) => m.copyWith(
          kind: kind,
          begin: begin,
          endsAt: endsAt,
          loot: m.carried(begin),
        ),
      ),
    MarchHome(:final slot, :final castle, :final stocks) => _copy(
      map: map.copyWith(
        marches: [
          for (final m in map.marches ?? const <March>[])
            if (m.slot != slot) m,
        ],
      ),
      army: army.copyWith(soldiers: castle),
      resources: _withStocks(stocks),
    ),
    PrisonersLoaded(:final prison) => _copy(map: map.copyWith(prison: prison)),
    LordMoved(:final fate) => _copy(map: map.copyWith(lord: fate)),
    WatchLineAdded(:final line) => _withLines([line]),
    WatchLinesLoaded(:final lines) => _withLines(lines),
    WatchListEnded() => _copy(map: map.copyWith(watchKnown: true)),
    WatchLineMoved(:final lineId, :final arrivesAt) => _withLines([
      for (final l in map.watchLines)
        if (l.lineId == lineId) l.arriving(arrivesAt),
    ]),
    WatchLineRemoved(:final lineId) => _copy(
      map: map.copyWith(
        watchLines: [
          for (final l in map.watchLines)
            if (l.lineId != lineId) l,
        ],
      ),
    ),
    ReportMetaLoaded(:final reports) => _copy(
      map: map.copyWith(reportMeta: reports),
    ),
    ReportReceived(:final report) => _copy(
      map: map.copyWith(
        reports: [
          report,
          for (final r in map.reports)
            if (r.id != report.id) r,
        ],
      ),
    ),
    MailMetaLoaded(:final mails) => _copy(
      social: social.copyWith(mails: mails),
    ),
    NoticeMetaLoaded(:final notices) => _copy(
      social: social.copyWith(notices: notices),
    ),
    MailReceived(:final mail) => _copy(
      social: social.copyWith(
        received: [
          mail,
          for (final m in social.received)
            if (m.id != mail.id) m,
        ],
      ),
    ),
    AnnouncementShown(:final text) => _copy(
      social: social.copyWith(
        announcements: [
          text,
          for (final a in social.announcements)
            if (a != text) a,
        ].take(SocialState.announcementsKept).toList(),
      ),
    ),
    RealmAccessLoaded(:final until) => _copy(
      realm: realm.copyWith(openUntil: until),
    ),
    RealmLoaded(:final monster, :final team) => _copy(
      realm: realm.copyWith(monster: monster, team: team),
    ),
    RealmSummoned(:final id, :final level, :final serial) => _copy(
      realm: realm.copyWith(
        monster: RealmMonster(
          id: id,
          level: level,
          hpPercent: RealmMonster.fullHp,
          serial: serial,
        ),
      ),
    ),
    RealmMonsterHit(:final hpPercent, :final autoHits) => _copy(
      realm: realm.copyWith(
        monster: realm.monster?.withHp(hpPercent, autoHits),
      ),
    ),
  };

  AccountState _withLines(List<WatchLine> lines) {
    final ids = {for (final l in lines) l.lineId};
    return _copy(
      map: map.copyWith(
        watchLines: [
          for (final l in map.watchLines)
            if (!ids.contains(l.lineId)) l,
          ...lines,
        ],
      ),
    );
  }
}
