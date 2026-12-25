import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../../domain/repositories/lord_source.dart';
import '../datasources/account_file_source.dart';

class AccountRepositoryImpl implements AccountRepository {
  final AccountFileSource _files;
  final LordSource _lords;

  const AccountRepositoryImpl(this._files, this._lords);

  @override
  Future<Result<List<Account>>> loadAccounts() => guard(() async {
    final ids = await _files.userIds();
    final lords = await _lords.latest(ids.toSet());
    return [
      for (final id in ids)
        Account(
          userId: id,
          lord: lords[id]?.lord,
          recordedAt: lords[id]?.recordedAt,
        ),
    ];
  });
}
