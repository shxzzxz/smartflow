import '../../helper/booking_context_fixtures.dart';
import '../../helper/ledger_configuration_override.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/credit/credit_command_api.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/database/database_provider.dart';
import '../../helper/test_app_database.dart';

void main() {
  test(
    'foreign consumption and refund keep independent rates and reverse all original balances',
    () async {
      final db = createTestDatabase();
      final container = ProviderContainer(
        overrides: [
          testLedgerConfigurationOverride(),
          appDatabaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });
      Money usd(String amount) => Money.parse(amount, currency: Currency.usd);
      BookingRates rates(String rate) => BookingRates(Currency.cny, {
        Currency.usd: BookingRates.decodeRate(rate),
      });
      final credit = await container
          .read(creditAccountAppServiceProvider)
          .createAccount(
            CreateCreditLiabilityAccountCommand(
              bookingRates: testBookingRates(),
              name: 'USD credit',
              kind: CreditLiabilityAccountKind.credit,
              openingBalance: Money.zero(Currency.usd),
              billingDay: 5,
              repaymentDay: 25,
            ),
          );
      await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'food-usd-test',
              name: 'Food',
              accountType: AccountType.expense,
            ),
          );
      final service = container.read(consumptionInstallmentAppServiceProvider);
      final result = await service.create(
        CreateConsumptionInstallmentCommand(
          liabilityAccountId: credit.id,
          amount: usd('100'),
          bookingRates: rates('7'),
          categoryAllocations: [
            ConsumptionInstallmentAllocation(
              accountId: 'food-usd-test',
              amount: usd('100'),
            ),
          ],
          settlementAllocations: [
            ConsumptionInstallmentAllocation(
              accountId: credit.id,
              amount: usd('100'),
            ),
          ],
          borrowingDate: DateTime(2026, 1, 1),
          occurredAt: DateTime(2026, 1, 1),
          stageTerms: InstallmentContractTerms.singleStage(
            totalPeriods: 2,
            firstDate: DateTime(2026, 2, 1),
            lastDate: DateTime(2026, 3, 1),
            method: InstallmentRepaymentMethod.equalPrincipal,
            accrual: InterestAccrualMethod.monthly,
            currency: Currency.cny,
          ),
        ),
      );
      final transactions = container.read(transactionQueryServiceProvider);
      final original = (await transactions.findTransactionDetail(
        result.purchaseTransactionId,
      ))!;
      expect(original.primaryAmount, usd('100'));
      expect(original.baseAmount, Money.parse('700', currency: Currency.cny));
      final refund = await service.createRefund(
        CreateConsumptionInstallmentRefundCommand(
          contractId: result.contractId,
          parentTransactionId: result.purchaseTransactionId,
          amount: usd('20'),
          bookingRates: rates('8'),
          occurredAt: DateTime(2026, 1, 2),
          categoryAllocations: [
            ConsumptionInstallmentAllocation(
              accountId: 'food-usd-test',
              amount: usd('20'),
            ),
          ],
          settlementAllocations: [
            ConsumptionInstallmentAllocation(
              accountId: credit.id,
              amount: usd('20'),
            ),
          ],
        ),
      );
      expect(
        (await transactions.findTransactionDetail(
          refund.refundTransactionId,
        ))!.baseAmount,
        Money.parse('160', currency: Currency.cny),
      );
      await service.editRefund(
        EditConsumptionInstallmentRefundCommand(
          transactionId: refund.refundTransactionId,
          contractId: result.contractId,
          parentTransactionId: result.purchaseTransactionId,
          bookingRates: rates('9'),
        ),
      );
      expect(
        (await transactions.findTransactionDetail(
          refund.refundTransactionId,
        ))!.baseAmount,
        Money.parse('180', currency: Currency.cny),
      );
      expect(
        (await transactions.findTransactionDetail(
          result.purchaseTransactionId,
        ))!.baseAmount,
        Money.parse('700', currency: Currency.cny),
      );
      final accounts = container.read(accountQueryServiceProvider);
      expect((await accounts.findAccountById(credit.id))!.balance, usd('80'));
      await service.deleteRefund(
        DeleteConsumptionInstallmentRefundCommand(
          transactionId: refund.refundTransactionId,
        ),
      );
      expect((await accounts.findAccountById(credit.id))!.balance, usd('100'));
      await service.delete(
        DeleteInstallmentCommand(contractId: result.contractId),
      );
      expect(
        (await accounts.findAccountById(credit.id))!.balance,
        Money.zero(Currency.usd),
      );
      expect(
        await transactions.findTransactionDetail(result.purchaseTransactionId),
        isNull,
      );
    },
  );
}
