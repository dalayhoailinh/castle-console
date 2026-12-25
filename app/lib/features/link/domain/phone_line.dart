import 'entities/account_order.dart';
import 'entities/account_view.dart';
import 'repositories/account_line.dart';
import 'repositories/windows_link.dart';

class PhoneLine implements AccountLine {
  final AccountLine windows;
  final AccountLine service;
  final Future<bool> Function(String ref) onDuty;

  const PhoneLine({
    required this.windows,
    required this.service,
    required this.onDuty,
  });

  Future<AccountView> _own(String ref, ViewCursor from) async =>
      (await service.watch(ref, from)).byPhone;

  @override
  Future<AccountView> watch(String ref, ViewCursor from) async {
    if (await onDuty(ref)) {
      try {
        return await _own(ref, from);
      } on LinkException catch (_) {}
    }
    try {
      return await windows.watch(ref, from);
    } on LinkException {
      try {
        return await _own(ref, from);
      } on LinkException catch (_) {}
      rethrow;
    }
  }

  @override
  Future<void> order(String ref, AccountOrder order) async {
    if (await onDuty(ref)) {
      try {
        return await service.order(ref, order);
      } on LinkException catch (_) {}
    }
    try {
      await windows.order(ref, order);
    } on LinkException catch (e) {
      if (e.failure != LinkFailure.unreachable || order is! SettingsOrder) {
        rethrow;
      }
      await service.order(ref, order);
    }
  }

  Future<void> orderPhone(String ref, AccountOrder order) =>
      service.order(ref, order);
}
