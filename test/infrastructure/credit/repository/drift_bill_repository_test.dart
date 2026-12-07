import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/valobj/bill_enums.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_bill_repository.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';

import '../../../helper/test_app_database.dart';

void main() {
  test('restores bill and bill item amounts in the account currency', () async {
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
        .into(database.bills)
        .insert(
          BillsCompanion.insert(
            id: 'usd-bill',
            accountId: 'usd-credit',
            period: 202601,
            status: BillStatus.open,
          ),
        );
    await database
        .into(database.billItems)
        .insert(
          BillItemsCompanion.insert(
            id: 'usd-bill-item',
            billId: 'usd-bill',
            itemType: BillItemType.installment,
            contractId: const Value('usd-contract'),
            scheduleId: const Value('usd-schedule'),
            repaymentDate: DateTime(2026, 2, 1),
            expectedPrincipalMinor: 10000,
            expectedInterestMinor: 250,
            expectedFeeMinor: 75,
            status: BillItemStatus.pending,
          ),
        );

    final repository = DriftBillRepository(database);
    final bill = (await repository.findBill('usd-bill'))!;
    final listedBill = (await repository.listBillsByAccount(
      'usd-credit',
    )).single;

    expect(bill.currency, Currency.usd);
    expect(
      bill.items.single.expectedPrincipal,
      const Money(minorUnits: 10000, currency: Currency.usd),
    );
    expect(
      bill.items.single.expectedInterest,
      const Money(minorUnits: 250, currency: Currency.usd),
    );
    expect(
      bill.expectedFee,
      const Money(minorUnits: 75, currency: Currency.usd),
    );
    expect(
      listedBill.pendingPrincipal,
      const Money(minorUnits: 10000, currency: Currency.usd),
    );

    await (database.delete(
      database.accounts,
    )..where((a) => a.id.equals('usd-credit'))).go();
    await expectLater(repository.findBill('usd-bill'), throwsStateError);
    await expectLater(
      repository.listBillsByAccount('usd-credit'),
      throwsStateError,
    );
    expect(await repository.listBillsByAccount('missing'), isEmpty);
  });
}
