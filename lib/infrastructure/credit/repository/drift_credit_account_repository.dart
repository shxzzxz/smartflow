import 'package:drift/drift.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../domain/credit/entity/credit_liability_account.dart';
import '../../../domain/credit/port/credit_account_repository.dart';
import '../../../domain/credit/valobj/credit_error_code.dart';
import '../../database/app_database.dart';
import '../../database/patch_value.dart';

class DriftCreditAccountRepository implements CreditAccountRepository {
  DriftCreditAccountRepository(this._database);

  final AppDatabase _database;

  @override
  Future<CreditLiabilityAccount?> findByAccountId(String accountId) async {
    final row = await (_database.select(
      _database.creditLiabilityAccounts,
    )..where((table) => table.accountId.equals(accountId))).getSingleOrNull();
    if (row == null) return null;
    return (await _mapRows([row])).single;
  }

  @override
  Future<List<CreditLiabilityAccount>> listAll() async {
    final rows = await _database
        .select(_database.creditLiabilityAccounts)
        .get();
    return _mapRows(rows);
  }

  @override
  Stream<Map<String, CreditLiabilityAccount>> watchByAccountId() {
    return _database
        .select(_database.creditLiabilityAccounts)
        .watch()
        .asyncMap(
          (rows) async => {
            for (final account in await _mapRows(rows))
              account.accountId: account,
          },
        );
  }

  @override
  Future<void> insert(CreditLiabilityAccountDraft draft) async {
    final account = CreditLiabilityAccount(
      id: draft.id,
      accountId: draft.accountId,
      kind: draft.kind,
      creditLimit: draft.creditLimit,
      billingDay: draft.billingDay,
      repaymentDay: draft.repaymentDay,
      billingDayToNext: draft.billingDayToNext,
    );
    final now = DateTime.now();
    await _database
        .into(_database.creditLiabilityAccounts)
        .insert(
          CreditLiabilityAccountsCompanion.insert(
            id: account.id,
            accountId: account.accountId,
            kind: account.kind,
            creditLimitMinor: Value(account.creditLimit?.minorUnits),
            billingDay: Value(account.billingDay),
            repaymentDay: Value(account.repaymentDay),
            billingDayToNext: Value(account.billingDayToNext),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  @override
  Future<void> update(
    String accountId,
    CreditLiabilityAccountPersistencePatch patch,
  ) async {
    final updated =
        await (_database.update(
          _database.creditLiabilityAccounts,
        )..where((table) => table.accountId.equals(accountId))).write(
          CreditLiabilityAccountsCompanion(
            creditLimitMinor: patch.creditLimit.toMappedValue(
              (money) => money.minorUnits,
            ),
            billingDay: patch.billingDay.toValue(),
            repaymentDay: patch.repaymentDay.toValue(),
            billingDayToNext: patch.billingDayToNext == null
                ? const Value.absent()
                : Value(patch.billingDayToNext!),
            updatedAt: Value(DateTime.now()),
          ),
        );
    if (updated != 1) {
      throw BusinessException(CreditErrorCode.accountPersistenceConflict);
    }
  }

  @override
  Future<void> delete(String accountId) async {
    await (_database.delete(
      _database.creditLiabilityAccounts,
    )..where((table) => table.accountId.equals(accountId))).go();
  }

  Future<List<CreditLiabilityAccount>> _mapRows(
    List<CreditLiabilityAccountRow> rows,
  ) async {
    if (rows.isEmpty) return const [];
    final accountIds = {for (final row in rows) row.accountId};
    final accounts = await (_database.select(
      _database.accounts,
    )..where((account) => account.id.isIn(accountIds))).get();
    final currencyByAccountId = {
      for (final account in accounts)
        account.id: Currency.parse(account.currencyCode),
    };
    for (final row in rows) {
      if (!currencyByAccountId.containsKey(row.accountId)) {
        throw StateError('Missing currency source account: ${row.accountId}');
      }
    }
    return [
      for (final row in rows)
        CreditLiabilityAccount(
          id: row.id,
          accountId: row.accountId,
          kind: row.kind,
          creditLimit: row.creditLimitMinor == null
              ? null
              : Money(
                  minorUnits: row.creditLimitMinor!,
                  currency: currencyByAccountId[row.accountId]!,
                ),
          billingDay: row.billingDay,
          repaymentDay: row.repaymentDay,
          billingDayToNext: row.billingDayToNext,
        ),
    ];
  }
}
