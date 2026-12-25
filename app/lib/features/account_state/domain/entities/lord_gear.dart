import 'package:equatable/equatable.dart';

class LordGear extends Equatable {
  final int serial; // the server's number for this piece
  final int item;
  final int colour;
  final List<(int, int)> gems;

  const LordGear({
    required this.serial,
    required this.item,
    required this.colour,
    this.gems = const [],
  });

  @override
  List<Object?> get props => [serial, item, colour, gems];
}

class GearState extends Equatable {
  static const slots = 8;

  final List<LordGear?>? worn;
  final Map<int, LordGear> owned; // serial -> piece

  const GearState({this.worn, this.owned = const {}});

  GearState copyWith({List<LordGear?>? worn, Map<int, LordGear>? owned}) =>
      GearState(worn: worn ?? this.worn, owned: owned ?? this.owned);

  @override
  List<Object?> get props => [worn, owned];
}
