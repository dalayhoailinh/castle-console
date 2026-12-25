import 'package:equatable/equatable.dart';

import '../../../account_state/domain/entities/quests.dart';

class CargoTrade extends Equatable {
  final DateTime at;
  final CargoOffer offer;

  const CargoTrade(this.at, this.offer);

  @override
  List<Object?> get props => [at, offer];
}
