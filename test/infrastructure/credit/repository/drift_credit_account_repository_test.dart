import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/valobj/credit_account_enums.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_credit_account_repository.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';

import '../../../helper/test_app_database.dart';

void main() {
  test('restores credit limit in the linked account currency', () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'usd-credit',
            name: 'USD credit',
            accountType: AccountType.liability,
            currencyCode: const Value('USD'),
          ),
        );
    await database
        .into(database.creditLiabilityAccounts)
        .insert(
          CreditLiabilityAccountsCompanion.insert(
            id: 'credit-extension',
            accountId: 'usd-credit',
            kind: CreditLiabilityAccountKind.loan,
            creditLimitMinor: const Value(250000),
          ),
        );

    final repository = DriftCreditAccountRepository(database);

    expect(
      (await repository.findByAccountId('usd-credit'))!.creditLimit,
      const Money(minorUnits: 250000, currency: Currency.usd),
    );
    expect(
      (await repository.listAll()).single.creditLimit,
      const Money(minorUnits: 250000, currency: Currency.usd),
    );

    await (database.delete(
      database.accounts,
    )..where((a) => a.id.equals('usd-credit'))).go();
    await expectLater(
      repository.findByAccountId('usd-credit'),
      throwsStateError,
    );
    await expectLater(repository.listAll(), throwsStateError);
  });
}
