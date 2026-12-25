abstract interface class GameRequests {
  static const maxIds = 10; // a few at a time, like the bot

  static List<int> newest(Iterable<int> ids, [int count = maxIds]) =>
      (ids.toList()..sort((a, b) => b.compareTo(a))).take(count).toList();

  bool mapZones(List<int> zones);

  bool leaveMap();

  bool guildMembers();

  bool helpOthers(List<int> serials);

  bool loadGifts();

  bool openGift(int serial);

  bool openAllGifts();

  bool deleteOpenedGifts();

  bool deleteBoughtGift(int serial);

  bool readMails(List<int> ids);

  bool readReports(List<int> ids);
}
