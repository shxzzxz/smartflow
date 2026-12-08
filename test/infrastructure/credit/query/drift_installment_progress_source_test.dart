import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/domain/credit/valobj/installment_enums.dart';
import 'package:smartflow/domain/credit/valobj/repayment_enums.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/infrastructure/credit/query/drift_installment_progress_source.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';

import '../../../helper/test_app_database.dart';

void main() {
  test('restores repayment facts in each contract currency', () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'usd-loan',
            name: 'USD loan',
            accountType: AccountType.liability,
            currencyCode: const Value('USD'),
          ),
        );
    await database
        .into(database.installmentContracts)
        .insert(
          InstallmentContractsCompanion.insert(
            id: 'usd-contract',
            liabilityAccountId: 'usd-loan',
            installmentType: InstallmentType.disbursement,
            principalMinor: 100000,
            borrowingDate: DateTime(2026, 1, 1),
            status: InstallmentContractStatus.active,
          ),
        );
    await database
        .into(database.repayments)
        .insert(
          RepaymentsCompanion.insert(
            id: 'usd-repayment',
            repaymentType: RepaymentType.prepayment.code,
            targetType: RepaymentTargetType.contract.code,
            targetId: 'usd-contract',
            repaymentDate: DateTime(2026, 2, 1),
          ),
        );
    await database
        .into(database.repaymentItems)
        .insert(
          RepaymentItemsCompanion.insert(
            id: 'usd-repayment-item',
            repaymentId: 'usd-repayment',
            allocatedPrincipalMinor: 20000,
            allocatedInterestMinor: 500,
            allocatedFeeMinor: 100,
            allocatedDiscountMinor: 0,
          ),
        );

    final result = await DriftInstallmentProgressSource(
      database,
    ).findRepaymentFacts({'usd-contract'});

    expect(result['usd-contract'], hasLength(1));
    expect(
      result['usd-contract']!.single.allocated.principal.currency,
      Currency.usd,
    );
    expect(
      result['usd-contract']!.single.allocated.interest.currency,
      Currency.usd,
    );

    await (database.delete(
      database.accounts,
    )..where((a) => a.id.equals('usd-loan'))).go();
    final source = DriftInstallmentProgressSource(database);
    await expectLater(
      source.findRepaymentFacts({'usd-contract'}),
      throwsStateError,
    );
    await database.delete(database.installmentContracts).go();
    await expectLater(
      source.findRepaymentFacts({'usd-contract'}),
      throwsStateError,
    );
    expect(await source.findRepaymentFacts({'missing'}), isEmpty);
  });
}
