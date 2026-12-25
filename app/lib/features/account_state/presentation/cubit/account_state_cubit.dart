import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../session/domain/entities/session_status.dart';
import '../../domain/entities/account_change.dart';
import '../../domain/entities/account_state.dart';

class AccountStateCubit extends Cubit<AccountState> {
  final DateTime Function() now;
  late final StreamSubscription<SessionStatus> _statuses;
  late final StreamSubscription<AccountChange> _news;
  final _changes = StreamController<AccountChange>.broadcast();

  AccountStateCubit({
    required Stream<SessionStatus> statuses,
    required Stream<AccountChange> changes,
    this.now = DateTime.now,
  }) : super(const AccountState()) {
    _statuses = statuses.listen(_onStatus);
    _news = changes.listen(_onChange);
  }

  Stream<AccountChange> get changes => _changes.stream;

  void _onStatus(SessionStatus status) {
    if (status case SessionConnecting(step: LoginStep.loginServer)) {
      emit(const AccountState());
    }
  }

  void _onChange(AccountChange change) {
    emit(state.apply(change, at: now()));
    _changes.add(change);
  }

  @override
  Future<void> close() async {
    await _statuses.cancel();
    await _news.cancel();
    unawaited(_changes.close());
    return super.close();
  }
}
