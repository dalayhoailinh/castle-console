import '../domain/entities/adventure.dart';

abstract final class AdventureTexts {
  static String kind(AdventureKind kind) => switch (kind) {
    AdventureKind.fortress => 'Bao Vây Pháo Đài',
    AdventureKind.raid => 'Dẫn dụ và Chinh phục',
    AdventureKind.rescue => 'Giải cứu Con tin',
    AdventureKind.deliver => 'Đưa Lệnh',
    AdventureKind.seed => 'Khe Tối',
    AdventureKind.treasure => 'Tìm kho báu',
    AdventureKind.conch => 'Ốc Ma Thuật',
  };

  static String hours(AdventureHours hours) => switch (hours) {
    AdventureHours.allDay => 'Cả ngày',
    AdventureHours.dayOnly => 'Chỉ ban ngày',
    AdventureHours.nightOnly => 'Chỉ ban đêm',
  };

  static String status(AdventureStatus status, AdventureHours hours) =>
      switch (status) {
        AdventureReady() => 'Làm được',
        AdventureWaiting(:final left) =>
          hours == AdventureHours.nightOnly
              ? 'Chờ trời tối (${short(left)})'
              : 'Chờ trời sáng (${short(left)})',
        AdventureMarching() => 'Đang hành quân',
        AdventureGrowing(:final left) => 'Cây đang lớn (${short(left)})',
        AdventureBloomed() => 'Hoa nở, chờ thu hoạch',
        AdventureMonsterFlower() => 'Nở ra quái',
        AdventureHarvesting() => 'Đang đi thu hoạch',
        AdventureRaidPending(:final left) =>
          'Quân Hắc Ám xuất phát sau ${short(left)}',
        AdventureRaidComing(:final left) =>
          'Quân Hắc Ám tới sau ${short(left)}',
        AdventureDone() => 'Xong, chờ nhận thưởng',
      };

  // "12:34"; minutes are not capped at 59
  static String short(Duration left) =>
      '${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}';
}
