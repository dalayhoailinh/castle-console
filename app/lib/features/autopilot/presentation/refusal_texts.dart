import '../domain/refusals.dart';

abstract final class RefusalTexts {
  static const _tooFast = 'thao tác quá nhanh';
  static const _noTroops = 'thiếu lính';
  static const _noStock = 'không đủ tài nguyên';
  static const _sessionRefused = 'server từ chối phiên này';
  static const _heroAway = 'tướng không ở trong thành';
  static const _energy = 'không đủ năng lượng';

  static const _texts = {
    ActionReply.useItem: {
      1: 'không đủ vật phẩm',
      3: 'thể lực đã đầy',
      10: 'quân đang dàn trận',
      11: 'chưa đáp ứng yêu cầu',
      12: 'vị trí mục tiêu đã thay đổi',
      13: 'vị trí mục tiêu đã thay đổi',
      14: 'không dùng được khiên khi đã dàn quân',
      15: 'đã đạt giới hạn',
      17: 'kho dự trữ đã đầy',
      24: 'năng lượng đã đầy',
      53: 'đang ở trạng thái Cuồng Chiến',
      68: _tooFast,
      69: 'chỉ huy đang bị cầm tù',
      128: _sessionRefused,
      129: _tooFast,
      130: 'không dùng được khiên trong Đấu Trường Rồng',
    },
    ActionReply.buy: {
      6: _tooFast,
      7: _sessionRefused,
      8: _tooFast,
      12: _sessionRefused,
    },
    ActionReply.speedup: {1: _tooFast},
    ActionReply.fromBag: {
      1: _tooFast,
      3: _noStock,
      4: _noStock,
      6: 'nghiên cứu đã khoá',
      12: 'vượt số tối đa mỗi mẻ',
      21: 'cấp này chưa mở',
    },
    ActionReply.buildRefused: {
      1: 'nhà đã ở cấp tối đa',
      3: _noStock,
      16: 'nội thất chưa đủ',
      17: _tooFast,
    },
    ActionReply.training: {2: _noStock},
    ActionReply.heal: {2: _noStock, 3: _tooFast},
    ActionReply.march: {
      2: _noTroops,
      4: 'mỏ đã có người',
      5: 'mỏ đã có người',
      6: 'quá xa',
      9: 'đang chuyển đổi',
      12: _tooFast,
    },
    ActionReply.marchReturn: {1: _tooFast},
    ActionReply.hunt: {
      1: 'quái không còn',
      2: 'phải ở trong bang',
      4: _heroAway,
      5: 'chưa nghiên cứu cấp quái này',
      6: _energy,
      11: _tooFast,
    },
    ActionReply.research: {
      1: 'hàng nghiên cứu đầy',
      5: _noStock,
      6: 'nghiên cứu đã khoá',
    },
    ActionReply.technolabe: {
      1: 'đang nghiên cứu',
      3: 'chưa đáp ứng yêu cầu',
      4: 'nghiên cứu đã khoá',
      5: 'chưa đáp ứng yêu cầu',
      6: 'chưa đáp ứng yêu cầu',
      7: 'chưa đáp ứng yêu cầu',
      8: 'thiếu Technolabe',
      10: 'không đủ Quặng Mana',
    },
    ActionReply.heroWear: {
      3: 'sai ô trang bị',
      4: 'tướng chưa đủ cấp mặc món này',
    },
    ActionReply.familiarTrain: {3: 'Cộng Sự chưa lên cấp tiếp được'},
    ActionReply.gear: {7: 'chỉ huy đang bị cầm tù'},
    ActionReply.shelter: {
      1: 'nơi trú ẩn đang có người',
      2: 'tướng không trú ẩn được',
      3: 'lính không trú ẩn được',
    },
    ActionReply.familiarSkill: {
      4: 'kỹ năng đang hồi chiêu',
      22: 'không có Tinh Chất Hắc Ám nào đang chuyển hoá',
      24: 'Cộng Sự chưa đủ sao',
    },
    ActionReply.adventureAttack: {2: _noTroops},
    ActionReply.adventureHunt: {4: _heroAway},
    ActionReply.realmMarch: {
      1: _tooFast,
      2: 'chưa đăng ký Cõi Ảo Ảnh',
      3: 'mỏ đã thay đổi',
      4: 'mỏ đã có người',
      5: 'chưa mở Xưởng Đá Trăng',
      6: 'hết ô đạo quân',
      8: 'anh hùng không tồn tại',
      9: 'Cộng Sự đang được dùng',
      10: _noTroops,
    },
    ActionReply.realmHunt: {
      1: 'quái không còn',
      4: _heroAway,
      5: 'chưa nghiên cứu cấp quái này',
      6: _energy,
      11: _tooFast,
      21: 'chưa đăng ký Cõi Ảo Ảnh',
    },
    ActionReply.labyrinth: {103: _tooFast},
    ActionReply.tycoon: {103: _tooFast},
    ActionReply.sweep: {6: 'không đủ thể lực'},
  };

  static String of(ActionReply reply, int code) {
    final text = _texts[reply]?[code];
    return text == null ? 'mã $code' : '$text (mã $code)';
  }
}
