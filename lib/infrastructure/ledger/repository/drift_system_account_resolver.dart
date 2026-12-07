import 'package:drift/drift.dart';

import '../../../domain/ledger/valobj/ledger_enum.dart';
import '../../../domain/ledger/port/system_account_resolver.dart';
import '../../database/app_database.dart';

class DriftSystemAccountResolver
    implements ReceivableSystemAccountResolver, ExchangeSystemAccountResolver {
  DriftSystemAccountResolver(this._database);

  final AppDatabase _database;
  final _cache = <SystemKey, Future<String>>{};

  @override
  Future<String> resolveExchangeDifference({required bool gain}) async {
    final key = gain ? SystemKey.exchangeGain : SystemKey.exchangeLoss;
    final type = gain ? AccountType.income : AccountType.expense;
    final id = 'builtin-${key.name}';
    // Older restored books need not contain an FX category until the first exchange.
    await _database
        .into(_database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: id,
            name: gain ? '汇兑收益' : '汇兑损失',
            accountType: type,
            systemKey: Value(key),
            source: const Value(AccountSource.builtin),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return (await (_database.select(_database.accounts)..where(
              (r) =>
                  r.systemKey.equalsValue(key) &
                  r.accountType.equalsValue(type),
            ))
            .getSingle())
        .id;
  }

  @override
  Future<String> resolveOpeningBalance() {
    return _resolve(
      systemKey: SystemKey.openingBalance,
      accountType: AccountType.equity,
      defaultName: '系统期初余额',
    );
  }

  @override
  Future<String> resolveAdvanceCompensationIncome() {
    return _resolve(
      systemKey: SystemKey.advanceCompensationIncome,
      accountType: AccountType.income,
      defaultName: '垫付补偿',
    );
  }

  @override
  Future<String> resolveInterestExpense() {
    return _resolve(
      systemKey: SystemKey.interestExpense,
      accountType: AccountType.expense,
      defaultName: '利息',
    );
  }

  @override
  Future<String> resolveFeeExpense() {
    return _resolve(
      systemKey: SystemKey.feeExpense,
      accountType: AccountType.expense,
      defaultName: '手续费',
    );
  }

  @override
  Future<String> resolveDiscountIncome() {
    return _resolve(
      systemKey: SystemKey.discountIncome,
      accountType: AccountType.income,
      defaultName: '优惠',
    );
  }

  @override
  Future<String> resolveInterestIncome() => _resolve(
    systemKey: SystemKey.interestIncome,
    accountType: AccountType.income,
    defaultName: '利息收入',
  );

  @override
  Future<String> resolveBadDebtExpense() => _resolve(
    systemKey: SystemKey.badDebtExpense,
    accountType: AccountType.expense,
    defaultName: '坏账损失',
  );

  @override
  Future<String> resolveDebtReliefIncome() => _resolve(
    systemKey: SystemKey.debtReliefIncome,
    accountType: AccountType.income,
    defaultName: '债务减免',
  );

  @override
  Future<String> resolveGhostAccount() {
    return _resolve(
      systemKey: SystemKey.ghostAccount,
      accountType: AccountType.equity,
      defaultName: '幽灵账户',
    );
  }

  Future<String> _resolve({
    required SystemKey systemKey,
    required AccountType accountType,
    required String defaultName,
  }) {
    return _cache.putIfAbsent(systemKey, () async {
      final existing =
          await (_database.select(_database.accounts)..where(
                (account) =>
                    account.systemKey.equalsValue(systemKey) &
                    account.accountType.equalsValue(accountType),
              ))
              .getSingleOrNull();
      if (existing != null) {
        return existing.id;
      }

      throw StateError(
        'Missing or invalid builtin account "$defaultName" '
        '($systemKey, $accountType).',
      );
    });
  }
}
