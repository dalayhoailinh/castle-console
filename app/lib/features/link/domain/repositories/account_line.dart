import '../entities/account_order.dart';
import '../entities/account_view.dart';

abstract interface class AccountLine {
  Future<AccountView> watch(String ref, ViewCursor from);

  Future<void> order(String ref, AccountOrder order);
}
