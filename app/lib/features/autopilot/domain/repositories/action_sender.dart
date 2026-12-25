import '../entities/intent.dart';
import '../refusals.dart';

abstract interface class ActionSender {
  bool send(AutoAction action);

  bool get hasWaiting;

  Stream<ActionAnswer> get answers;

  ({AutoAction action, DateTime at})? get lastSent;
}
