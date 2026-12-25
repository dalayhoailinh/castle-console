import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/account_settings.dart';
import '../../domain/repositories/settings_store.dart';
import '../../domain/settings_changes.dart';

class SettingsState extends Equatable {
  final AccountSettings saved;
  final AccountSettings draft;

  const SettingsState({
    this.saved = const AccountSettings(),
    this.draft = const AccountSettings(),
  });

  bool get isDirty => saved != draft;

  @override
  List<Object?> get props => [saved, draft];
}

class SettingsCubit extends Cubit<SettingsState> {
  final int userId;
  final SettingsStore store;
  Future<void> _writing = Future.value();

  late final Future<void> loaded;

  SettingsCubit({required this.userId, required this.store})
    : super(const SettingsState()) {
    loaded = _load();
  }

  AccountSettings get saved => state.saved;

  Future<void> _load() async {
    final saved = await store.load(userId);
    if (isClosed) return;
    emit(
      SettingsState(saved: saved, draft: state.isDirty ? state.draft : saved),
    );
  }

  void setFlag(BoolSetting setting, bool value) =>
      _edit(state.draft.withFlag(setting, value));

  void setNumber(IntSetting setting, int value) =>
      _edit(state.draft.withNumber(setting, value));

  void setList(ListSetting setting, List<int> value) =>
      _edit(state.draft.withList(setting, value));

  void setTargets(TargetSetting setting, Map<int, int> value) =>
      _edit(state.draft.withTargets(setting, value));

  void _edit(AccountSettings draft) {
    if (isClosed || draft == state.draft) return;
    emit(SettingsState(saved: state.saved, draft: draft));
  }

  Future<void> save() {
    if (isClosed || !state.isDirty) return _writing;
    final next = state.draft;
    emit(SettingsState(saved: next, draft: next));
    return _writing = _writing.then((_) => store.save(userId, next));
  }

  void discard() {
    if (isClosed || !state.isDirty) return;
    emit(SettingsState(saved: state.saved, draft: state.saved));
  }

  Future<void> merge(Map<String, Object?> changes) async {
    await loaded;
    if (isClosed) return;
    final saved = SettingsChanges.apply(state.saved, changes);
    emit(
      SettingsState(
        saved: saved,
        draft: SettingsChanges.apply(state.draft, changes),
      ),
    );
    await (_writing = _writing.then((_) => store.save(userId, saved)));
  }

  void follow(AccountSettings saved) {
    if (isClosed) return;
    final edits = SettingsChanges.between(state.saved, state.draft);
    emit(
      SettingsState(saved: saved, draft: SettingsChanges.apply(saved, edits)),
    );
  }

  void unsaved(AccountSettings saved) {
    if (!isClosed) emit(SettingsState(saved: saved, draft: state.draft));
  }

  @override
  Future<void> close() async {
    await _writing;
    return super.close();
  }
}
