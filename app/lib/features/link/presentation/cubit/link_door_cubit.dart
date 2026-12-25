import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/pairing.dart';
import '../../domain/entities/phone_self.dart';
import '../../domain/repositories/link_door.dart';

class LinkDoorState extends Equatable {
  final bool open;
  final bool busy;
  final Pairing? pairing;
  final DateTime? lastVisit;
  final PhoneSelf? phone;
  final String? error;

  const LinkDoorState({
    this.open = false,
    this.busy = false,
    this.pairing,
    this.lastVisit,
    this.phone,
    this.error,
  });

  @override
  List<Object?> get props => [open, busy, pairing, lastVisit, phone, error];
}

class LinkDoorCubit extends Cubit<LinkDoorState> {
  final LinkDoor door;

  LinkDoorCubit(this.door) : super(const LinkDoorState());

  Future<void> restore() async {
    if (await door.wasOpen()) await setOpen(true);
  }

  Future<void> setOpen(bool open) async {
    emit(LinkDoorState(open: open, busy: true, lastVisit: door.lastVisit));
    try {
      open ? await door.open() : await door.close();
      if (isClosed) return;
      emit(LinkDoorState(open: open, lastVisit: door.lastVisit));
      if (open) await refresh();
    } on LinkDoorException catch (e) {
      if (!isClosed) emit(LinkDoorState(error: e.message));
    }
  }

  Future<void> refresh() async {
    if (!state.open || state.busy) return;
    final pairing = await door.pairing();
    if (isClosed || !state.open) return;
    emit(
      LinkDoorState(
        open: true,
        pairing: pairing,
        lastVisit: door.lastVisit,
        phone: door.phone,
      ),
    );
  }

  Future<void> newKey() async {
    await door.newKey();
    await refresh();
  }
}
