import 'package:smartflow/core/money/currency.dart';
import '../../helper/booking_context_fixtures.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/credit/credit_command_api.dart';
import 'package:smartflow/domain/credit/port/credit_ledger_port.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/shared/transaction_runner.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/domain/credit/port/bill_repository.dart';
import 'package:smartflow/domain/credit/port/credit_account_repository.dart';
import 'package:smartflow/domain/credit/port/installment_repository.dart';
import 'package:smartflow/domain/credit/port/installment_refund_reduction_repository.dart';
import 'package:smartflow/domain/credit/port/repayment_repository.dart';
import 'package:smartflow/domain/credit/entity/installment_refund_reduction.dart';
import '../../helper/sequential_id_generator.dart';

void main() {
  group('InstallmentContractAppServiceImpl', () {
    test(
      'creates a purchase transaction and PURCHASE contract in one use case',
      () async {
        final fixture = _Fixture();
        fixture.creditAccounts.accounts['credit-liability'] =
            CreditLiabilityAccount(
              id: 'credit-ext',
              accountId: 'credit-liability',
              kind: CreditLiabilityAccountKind.credit,
              billingDay: 5,
              repaymentDay: 25,
              billingDayToNext: true,
            );

        final result = await fixture.consumption.create(
          CreateConsumptionInstallmentCommand(
            bookingRates: testBookingRates(),
            liabilityAccountId: 'credit-liability',
            amount: const Money(minorUnits: 140000, currency: Currency.cny),
            categoryAllocations: const [
              ConsumptionInstallmentAllocation(
                accountId: 'expense-phone',
                amount: Money(minorUnits: 140000, currency: Currency.cny),
              ),
            ],
            settlementAllocations: const [
              ConsumptionInstallmentAllocation(
                accountId: 'asset-cash',
                amount: Money(minorUnits: 20000, currency: Currency.cny),
              ),
              ConsumptionInstallmentAllocation(
                accountId: 'credit-liability',
                amount: Money(minorUnits: 120000, currency: Currency.cny),
              ),
            ],
            borrowingDate: DateTime(2026, 6, 1),
            occurredAt: DateTime(2026, 6, 1, 12),
            name: '手机分期',
            isExcludedFromStats: true,
            isExcludedFromBudget: true,
            stageTerms: InstallmentContractTerms.singleStage(
              id: 'stage-1',
              totalPeriods: 2,
              firstDate: DateTime(2026, 7, 10),
              lastDate: DateTime(2026, 8, 10),
              method: InstallmentRepaymentMethod.equalPrincipal,
              accrual: InterestAccrualMethod.monthly,
              feeMinor: 1200,
              currency: Currency.cny,
            ),
          ),
        );

        final contract = fixture.installments.contracts[result.contractId]!;
        expect(result.purchaseTransactionId, 'tx-expense-1');
        expect(contract.installmentType, InstallmentType.purchase);
        expect(contract.sourceRefId, result.purchaseTransactionId);
        expect(
          contract.principal,
          const Money(minorUnits: 120000, currency: Currency.cny),
        );
        expect(
          fixture.posting.expenseCommands.single.ownership?.ownerId,
          result.contractId,
        );
        expect(
          fixture.posting.expenseCommands.single.settlementAllocations.map(
            (allocation) =>
                (allocation.accountId, allocation.amount.minorUnits),
          ),
          [('asset-cash', 20000), ('credit-liability', 120000)],
        );
        expect(
          fixture.posting.expenseCommands.single.isExcludedFromStats,
          isTrue,
        );
        expect(
          fixture.posting.expenseCommands.single.isExcludedFromBudget,
          isTrue,
        );
      },
    );

    test(
      'limits refund principal to unpaid schedules after the refund date',
      () async {
        final fixture = _Fixture();
        fixture.installments.putContract(
          _purchaseContract(id: 'purchase-contract', ratePpm: 36000),
        );
        fixture.installments.putSchedules('purchase-contract', [
          _schedule(
            id: 'schedule-1',
            contractId: 'purchase-contract',
            periodNo: 1,
            principal: const Money(minorUnits: 60000, currency: Currency.cny),
          ),
          _schedule(
            id: 'schedule-2',
            contractId: 'purchase-contract',
            periodNo: 2,
            principal: const Money(minorUnits: 60000, currency: Currency.cny),
          ),
        ]);
        fixture.refundReductions.reductions['previous'] =
            InstallmentRefundReduction(
              id: 'previous',
              contractId: 'purchase-contract',
              refundTransactionId: 'refund-previous',
              principal: const Money(minorUnits: 40000, currency: Currency.cny),
              occurredAt: DateTime(2026, 6, 20),
              createdAt: DateTime(2026, 6, 20),
            );

        final result = await fixture.consumption.createRefund(
          CreateConsumptionInstallmentRefundCommand(
            bookingRates: testBookingRates(),
            contractId: 'purchase-contract',
            parentTransactionId: 'purchase-tx',
            amount: const Money(minorUnits: 100000, currency: Currency.cny),
            categoryAllocations: const [
              ConsumptionInstallmentAllocation(
                accountId: 'expense-phone',
                amount: Money(minorUnits: 100000, currency: Currency.cny),
              ),
            ],
            settlementAllocations: const [
              ConsumptionInstallmentAllocation(
                accountId: 'credit-liability',
                amount: Money(minorUnits: 80000, currency: Currency.cny),
              ),
              ConsumptionInstallmentAllocation(
                accountId: 'asset-cash',
                amount: Money(minorUnits: 20000, currency: Currency.cny),
              ),
            ],
            occurredAt: DateTime(2026, 7, 1),
          ),
        );

        expect(
          result.principalReduction,
          const Money(minorUnits: 80000, currency: Currency.cny),
        );
        expect(
          {
            for (final allocation
                in fixture.ledger.refundCommands.single.settlementAllocations)
              allocation.accountId: allocation.amount.minorUnits,
          },
          {'credit-liability': 80000, 'asset-cash': 20000},
        );
        expect(
          fixture.refundReductions.byTransaction('tx-refund-1')!.principal,
          const Money(minorUnits: 80000, currency: Currency.cny),
        );
        expect(
          fixture.installments.contracts['purchase-contract']!.status,
          InstallmentContractStatus.active,
        );
        expect(
          (await fixture.installments.listSchedules(
            'purchase-contract',
          )).any((row) => row.expectedInterest.minorUnits > 0),
          isTrue,
        );

        await fixture.consumption.editRefund(
          EditConsumptionInstallmentRefundCommand(
            transactionId: 'tx-refund-1',
            contractId: 'purchase-contract',
            parentTransactionId: 'purchase-tx',
            amount: const Money(minorUnits: 60000, currency: Currency.cny),
            categoryAllocations: const [
              ConsumptionInstallmentAllocation(
                accountId: 'expense-phone',
                amount: Money(minorUnits: 60000, currency: Currency.cny),
              ),
            ],
            settlementAllocations: const [
              ConsumptionInstallmentAllocation(
                accountId: 'credit-liability',
                amount: Money(minorUnits: 60000, currency: Currency.cny),
              ),
            ],
            occurredAt: DateTime(2026, 7, 2),
          ),
        );
        expect(
          fixture.refundReductions.byTransaction('tx-refund-1')!.principal,
          const Money(minorUnits: 60000, currency: Currency.cny),
        );
        expect(
          fixture.installments.contracts['purchase-contract']!.status,
          InstallmentContractStatus.active,
        );

        await fixture.consumption.deleteRefund(
          const DeleteConsumptionInstallmentRefundCommand(
            transactionId: 'tx-refund-1',
          ),
        );
        expect(fixture.refundReductions.byTransaction('tx-refund-1'), isNull);
        expect(
          fixture.installments.contracts['purchase-contract']!.status,
          InstallmentContractStatus.active,
        );
      },
    );

    test(
      'deleting a purchase contract deletes its purchase transaction',
      () async {
        final fixture = _Fixture();
        fixture.installments.putContract(
          _purchaseContract(id: 'purchase-contract'),
        );
        fixture.installments.putSchedules('purchase-contract', [
          _schedule(
            id: 'schedule-1',
            contractId: 'purchase-contract',
            periodNo: 1,
          ),
        ]);

        await fixture.consumption.delete(
          const DeleteInstallmentCommand(contractId: 'purchase-contract'),
        );

        expect(fixture.ledger.deletedTransactionIds, ['purchase-tx']);
        expect(fixture.installments.contracts, isEmpty);
      },
    );

    test('uses only unpaid schedules after the refund date', () async {
      final fixture = _Fixture();
      fixture.installments.putContract(
        _purchaseContract(id: 'purchase-contract'),
      );
      fixture.installments.putSchedules('purchase-contract', [
        _schedule(
          id: 'schedule-1',
          contractId: 'purchase-contract',
          periodNo: 1,
          principal: const Money(minorUnits: 60000, currency: Currency.cny),
          date: DateTime(2026, 7, 10),
        ),
        _schedule(
          id: 'schedule-2',
          contractId: 'purchase-contract',
          periodNo: 2,
          principal: const Money(minorUnits: 60000, currency: Currency.cny),
          date: DateTime(2026, 8, 10),
        ),
      ]);

      expect(
        await fixture.consumption.refundablePrincipal(
          contractId: 'purchase-contract',
          refundDate: DateTime(2026, 7, 9),
        ),
        const Money(minorUnits: 120000, currency: Currency.cny),
      );
      expect(
        await fixture.consumption.refundablePrincipal(
          contractId: 'purchase-contract',
          refundDate: DateTime(2026, 7, 10),
        ),
        const Money(minorUnits: 60000, currency: Currency.cny),
      );
      expect(
        await fixture.consumption.refundablePrincipal(
          contractId: 'purchase-contract',
          refundDate: DateTime(2026, 8, 10),
        ),
        Money.zero(Currency.cny),
      );
    });

    test(
      'rejects a liability allocation above the dated future principal',
      () async {
        final fixture = _Fixture();
        fixture.installments.putContract(
          _purchaseContract(id: 'purchase-contract'),
        );
        fixture.installments.putSchedules('purchase-contract', [
          _schedule(
            id: 'schedule-1',
            contractId: 'purchase-contract',
            periodNo: 1,
            principal: const Money(minorUnits: 60000, currency: Currency.cny),
            date: DateTime(2026, 7, 10),
          ),
          _schedule(
            id: 'schedule-2',
            contractId: 'purchase-contract',
            periodNo: 2,
            principal: const Money(minorUnits: 60000, currency: Currency.cny),
            date: DateTime(2026, 8, 10),
          ),
        ]);

        await expectLater(
          () => fixture.consumption.createRefund(
            CreateConsumptionInstallmentRefundCommand(
              bookingRates: testBookingRates(),
              contractId: 'purchase-contract',
              parentTransactionId: 'purchase-tx',
              amount: const Money(minorUnits: 130000, currency: Currency.cny),
              categoryAllocations: const [
                ConsumptionInstallmentAllocation(
                  accountId: 'expense-phone',
                  amount: Money(minorUnits: 130000, currency: Currency.cny),
                ),
              ],
              settlementAllocations: const [
                ConsumptionInstallmentAllocation(
                  accountId: 'credit-liability',
                  amount: Money(minorUnits: 130000, currency: Currency.cny),
                ),
              ],
              occurredAt: DateTime(2026, 7, 1),
            ),
          ),
          throwsA(isA<BusinessException>()),
        );
      },
    );

    test(
      'updates posted time through the existing refund edit command',
      () async {
        final fixture = _Fixture();
        fixture.installments.putContract(
          _purchaseContract(id: 'purchase-contract'),
        );
        fixture.installments.putSchedules('purchase-contract', [
          _schedule(
            id: 'schedule-1',
            contractId: 'purchase-contract',
            periodNo: 1,
          ),
        ]);
        final before = fixture.installments
            .schedulesFor('purchase-contract')
            .map((schedule) => schedule.expectedPrincipal)
            .toList();

        await fixture.consumption.editRefund(
          EditConsumptionInstallmentRefundCommand(
            transactionId: 'refund-1',
            contractId: 'purchase-contract',
            parentTransactionId: 'purchase-tx',
            postedAt: DateTime(2026, 7, 3),
          ),
        );

        expect(
          fixture.ledger.editRefundCommands.single.postedAt,
          DateTime(2026, 7, 3),
        );
        expect(
          fixture.installments
              .schedulesFor('purchase-contract')
              .map((schedule) => schedule.expectedPrincipal),
          before,
        );
      },
    );

    test(
      'creates disbursement contract without borrowing transaction',
      () async {
        final fixture = _Fixture();

        final result = await fixture.disbursement.create(
          _createDisbursementCommand(disbursementAccountId: null),
        );

        expect(result.disbursementTransactionId, isNull);
        expect(fixture.posting.borrowingCommands, isEmpty);
        final contract = fixture.installments.contracts[result.contractId]!;
        expect(contract.sourceRefId, isNull);
        expect(
          fixture.installments.schedulesFor(result.contractId),
          hasLength(2),
        );
      },
    );

    test(
      'marks borrowing owner when disbursement transaction is created',
      () async {
        final fixture = _Fixture();
        final borrowingAt = DateTime(2026, 6, 1, 14, 30);

        final result = await fixture.disbursement.create(
          _createDisbursementCommand(
            disbursementAccountId: 'asset-cash',
            borrowingDate: borrowingAt,
          ),
        );

        expect(result.disbursementTransactionId, 'tx-borrowing-1');
        expect(
          fixture.posting.borrowingCommands.single.occurredAt,
          borrowingAt,
        );
        expect(
          fixture.installments.contracts[result.contractId]!.borrowingDate,
          DateTime(2026, 6, 1),
        );
        expect(
          fixture.posting.borrowingCommands.single.receiveAccountId,
          'asset-cash',
        );
        final ownership = fixture.update.ownershipCommands.single.ownership;
        expect(ownership.ownerType, installmentOwnerType);
        expect(ownership.ownerId, result.contractId);
      },
    );

    test(
      'creates and links a borrowing transaction for a recorded contract',
      () async {
        final fixture = _Fixture();
        final created = await fixture.disbursement.create(
          _createDisbursementCommand(disbursementAccountId: null),
        );
        final occurredAt = DateTime(2026, 7, 15, 14, 30);

        final result = await fixture.disbursement.createBorrowingTransaction(
          CreateDisbursementTransactionCommand(
            bookingRates: testBookingRates(),
            contractId: created.contractId,
            receiveAccountId: 'asset-cash',
            occurredAt: occurredAt,
          ),
        );

        expect(result.transactionId, 'tx-borrowing-1');
        final command = fixture.posting.borrowingCommands.single;
        expect(
          command.amount,
          const Money(minorUnits: 120000, currency: Currency.cny),
        );
        expect(command.liabilityAccountId, 'loan-liability');
        expect(command.receiveAccountId, 'asset-cash');
        expect(command.occurredAt, occurredAt);
        final ownership = fixture.update.ownershipCommands.single.ownership;
        expect(ownership.ownerType, installmentOwnerType);
        expect(ownership.ownerId, created.contractId);
        final contract = fixture.installments.contracts[created.contractId]!;
        expect(contract.sourceRefId, result.transactionId);
      },
    );

    test('rejects duplicate borrowing transactions', () async {
      final fixture = _Fixture();
      final created = await fixture.disbursement.create(
        _createDisbursementCommand(disbursementAccountId: null),
      );

      await fixture.disbursement.createBorrowingTransaction(
        CreateDisbursementTransactionCommand(
          bookingRates: testBookingRates(),
          contractId: created.contractId,
          receiveAccountId: 'asset-cash',
          occurredAt: DateTime(2026, 7, 15),
        ),
      );
      await expectLater(
        fixture.disbursement.createBorrowingTransaction(
          CreateDisbursementTransactionCommand(
            bookingRates: testBookingRates(),
            contractId: created.contractId,
            receiveAccountId: 'asset-bank',
            occurredAt: DateTime(2026, 7, 16),
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(fixture.posting.borrowingCommands, hasLength(1));
    });

    test(
      'does not create a borrowing transaction for another contract type',
      () async {
        final fixture = _Fixture();
        fixture.installments.putContract(
          _purchaseContract(id: 'purchase-contract'),
        );

        await expectLater(
          fixture.disbursement.createBorrowingTransaction(
            CreateDisbursementTransactionCommand(
              bookingRates: testBookingRates(),
              contractId: 'purchase-contract',
              receiveAccountId: 'asset-cash',
              occurredAt: DateTime(2026, 6, 1),
            ),
          ),
          throwsA(isA<BusinessException>()),
        );
        expect(fixture.posting.borrowingCommands, isEmpty);
      },
    );

    test(
      'updates contract details through the dedicated details command',
      () async {
        final fixture = _Fixture();
        final created = await fixture.disbursement.create(
          _createDisbursementCommand(disbursementAccountId: null),
        );

        await fixture.service.updateContractDetails(
          UpdateContractDetailsCommand(
            contractId: created.contractId,
            name: '家庭贷款',
            note: Patch<String>.set('已核对'),
          ),
        );

        final contract = fixture.installments.contracts[created.contractId]!;
        expect(contract.name, '家庭贷款');
        expect(contract.note, '已核对');
      },
    );

    test('keeps configured dates for cash installment schedules', () async {
      final fixture = _Fixture();
      fixture.creditAccounts.accounts['credit-liability'] =
          CreditLiabilityAccount(
            id: 'credit-ext',
            accountId: 'credit-liability',
            kind: CreditLiabilityAccountKind.credit,
            billingDay: 5,
            repaymentDay: 25,
            billingDayToNext: true,
          );

      final result = await fixture.disbursement.create(
        _createDisbursementCommand(
          liabilityAccountId: 'credit-liability',
          disbursementAccountId: null,
          borrowingDate: DateTime(2026, 6, 4),
          firstRepaymentDate: DateTime(2026, 6, 10),
          lastRepaymentDate: DateTime(2026, 7, 10),
        ),
      );

      final contract = fixture.installments.contracts[result.contractId]!;
      expect(contract.stageTerms.firstDate, DateTime(2026, 6, 10));
      expect(contract.stageTerms.lastDate, DateTime(2026, 7, 10));
      expect(
        fixture.installments
            .schedulesFor(result.contractId)
            .map((s) => s.expectedRepaymentDate),
        [DateTime(2026, 6, 10), DateTime(2026, 7, 10)],
      );
    });

    test(
      'updates parameter snapshot without recalculating schedules',
      () async {
        final fixture = _Fixture();
        fixture.installments.putContract(_contract(id: 'contract-1'));
        fixture.installments.putSchedules('contract-1', [
          _schedule(
            id: 'schedule-1',
            contractId: 'contract-1',
            periodNo: 1,
            principal: const Money(minorUnits: 5000, currency: Currency.cny),
            date: DateTime(2026, 7, 10),
          ),
        ]);

        await fixture.editing.updateContract(
          UpdateContractCommand(
            contractId: 'contract-1',
            stageTerms: InstallmentContractTerms.singleStage(
              id: 'contract-1:stage:1',
              totalPeriods: 2,
              firstDate: DateTime(2026, 8, 10),
              lastDate: DateTime(2026, 9, 10),
              method: InstallmentRepaymentMethod.equalPrincipal,
              accrual: InterestAccrualMethod.monthly,
              feeMinor: 900,
              currency: Currency.cny,
            ),
          ),
        );

        final contract = fixture.installments.contracts['contract-1']!;
        expect(contract.stageTerms.totalPeriods, 2);
        expect(contract.stageTerms.firstDate, DateTime(2026, 8, 10));
        final schedule = fixture.installments.schedulesFor('contract-1').single;
        expect(schedule.expectedRepaymentDate, DateTime(2026, 7, 10));
        expect(
          schedule.expectedPrincipal,
          const Money(minorUnits: 5000, currency: Currency.cny),
        );
      },
    );

    test(
      'explicit recalculation rebuilds all amounts and dates while retaining skipped intent',
      () async {
        final fixture = _Fixture();
        fixture.installments.putContract(
          _contract(
            id: 'contract-1',
            principal: const Money(minorUnits: 10000, currency: Currency.cny),
            totalFeeMinor: 300,
            repaymentMethod: InstallmentRepaymentMethod.equalPrincipal,
          ),
        );
        fixture.installments.putSchedules('contract-1', [
          _schedule(
            id: 'schedule-1',
            contractId: 'contract-1',
            periodNo: 1,
            status: InstallmentScheduleStatus.skipped,
            principal: const Money(minorUnits: 99, currency: Currency.cny),
            date: DateTime(2026, 7, 10),
          ),
          _schedule(
            id: 'schedule-2',
            contractId: 'contract-1',
            periodNo: 2,
            principal: const Money(minorUnits: 1, currency: Currency.cny),
            fee: Money.zero(Currency.cny),
            date: DateTime(2026, 9, 10),
          ),
          _schedule(
            id: 'schedule-3',
            contractId: 'contract-1',
            periodNo: 3,
            principal: const Money(minorUnits: 1, currency: Currency.cny),
            fee: Money.zero(Currency.cny),
            date: DateTime(2026, 11, 10),
          ),
        ]);

        final command = PreviewContractRecalculationCommand(
          contractId: 'contract-1',
          stageTerms: InstallmentContractTerms.singleStage(
            id: 'contract-1:stage:1',
            totalPeriods: 3,
            firstDate: DateTime(2026, 7, 10),
            lastDate: DateTime(2026, 10, 10),
            method: InstallmentRepaymentMethod.equalPrincipal,
            ratePeriod: null,
            ratePpm: null,
            accrual: InterestAccrualMethod.monthly,
            feeMinor: 500,
            currency: Currency.cny,
          ),
        );
        final preview = await fixture.planService.previewContractRecalculation(
          command,
        );
        await fixture.editing.updateContract(
          UpdateContractCommand(
            contractId: command.contractId,
            stageTerms: command.stageTerms,
            regeneratePlan: true,
            planPreviewToken: preview.token,
          ),
        );

        // 跳过状态不冻结计划金额；完整条款决定本金、手续费及日期。
        expect(
          preview.schedules.skip(1).map((row) => row.expectedRepaymentDate),
          [DateTime(2026, 8, 10), DateTime(2026, 10, 10)],
        );
        final schedules = fixture.installments.schedulesFor('contract-1');
        expect(
          preview.schedules
              .skip(1)
              .map((row) => row.expectedPrincipal.minorUnits),
          [3333, 3334],
        );
        expect(
          preview.schedules.skip(1).map((row) => row.expectedFee.minorUnits),
          [167, 166],
        );
        expect(
          schedules[0].expectedPrincipal,
          const Money(minorUnits: 3333, currency: Currency.cny),
        );
        expect(schedules[0].status, InstallmentScheduleStatus.skipped);
        expect(
          schedules[1].expectedPrincipal,
          preview.schedules[1].expectedPrincipal,
        );
        expect(schedules[1].expectedFee, preview.schedules[1].expectedFee);
        expect(schedules[1].expectedRepaymentDate, DateTime(2026, 8, 10));
        expect(schedules[2].expectedRepaymentDate, DateTime(2026, 10, 10));
      },
    );

    test(
      'explicit recalculation allocates principal even when the final row is skipped',
      () async {
        final fixture = _Fixture();
        fixture.installments.putContract(
          _contract(
            id: 'contract-1',
            principal: const Money(minorUnits: 10000, currency: Currency.cny),
            repaymentMethod: InstallmentRepaymentMethod.equalPrincipal,
          ),
        );
        fixture.installments.putSchedules('contract-1', [
          _schedule(
            id: 'schedule-1',
            contractId: 'contract-1',
            periodNo: 1,
            principal: const Money(minorUnits: 5000, currency: Currency.cny),
            date: DateTime(2026, 7, 10),
          ),
          _schedule(
            id: 'schedule-2',
            contractId: 'contract-1',
            periodNo: 2,
            status: InstallmentScheduleStatus.skipped,
            principal: const Money(minorUnits: 1000, currency: Currency.cny),
            date: DateTime(2026, 8, 10),
          ),
        ]);

        final preview = await fixture.planService.previewContractRecalculation(
          PreviewContractRecalculationCommand(contractId: 'contract-1'),
        );
        expect(
          preview.schedules.fold<int>(
            0,
            (sum, row) => sum + row.expectedPrincipal.minorUnits,
          ),
          10000,
        );
      },
    );

    test(
      'explicit recalculation regenerates pending dates from edited terms',
      () async {
        final fixture = _Fixture();
        final result = await fixture.disbursement.create(
          CreateDisbursementInstallmentCommand(
            bookingRates: testBookingRates(),
            liabilityAccountId: 'loan-liability',
            principal: const Money(minorUnits: 120000, currency: Currency.cny),
            borrowingAt: DateTime(2026, 6, 14),
            stageTerms: InstallmentContractTerms.singleStage(
              id: 'stage-1',
              totalPeriods: 12,
              firstDate: DateTime(2026, 7, 12),
              method: InstallmentRepaymentMethod.interestFirst,
              accrual: InterestAccrualMethod.daily,
              currency: Currency.cny,
            ),
          ),
        );

        final preview = await fixture.planService.previewContractRecalculation(
          PreviewContractRecalculationCommand(
            contractId: result.contractId,
            stageTerms: InstallmentContractTerms.singleStage(
              id: fixture
                  .installments
                  .contracts[result.contractId]!
                  .stageTerms
                  .stages
                  .single
                  .id,
              totalPeriods: 12,
              firstDate: DateTime(2026, 8, 12),
              lastDate: DateTime(2027, 7, 12),
              method: InstallmentRepaymentMethod.interestFirst,
              ratePeriod: null,
              ratePpm: null,
              accrual: InterestAccrualMethod.daily,
              feeMinor: 0,
              currency: Currency.cny,
            ),
          ),
        );

        expect(preview.schedules, hasLength(12));
        expect(
          preview.schedules.first.expectedRepaymentDate,
          DateTime(2026, 8, 12),
        );
        expect(
          preview.schedules.last.expectedRepaymentDate,
          DateTime(2027, 7, 12),
        );
      },
    );

    test(
      'manual schedule patches allow skipped rows without clearing the skipped intent',
      () async {
        final fixture = _Fixture();
        fixture.installments.putContract(_contract(id: 'contract-1'));
        fixture.installments.putSchedules('contract-1', [
          _schedule(
            id: 'schedule-1',
            contractId: 'contract-1',
            periodNo: 1,
            status: InstallmentScheduleStatus.skipped,
          ),
        ]);

        await fixture.editing.updateContract(
          UpdateContractCommand(
            contractId: 'contract-1',
            schedulePatches: [
              SchedulePendingPatch(
                periodNo: 1,
                expectedPrincipal: const Money(
                  minorUnits: 200,
                  currency: Currency.cny,
                ),
              ),
            ],
          ),
        );
        expect(
          fixture.installments
              .schedulesFor('contract-1')
              .single
              .expectedPrincipal
              .minorUnits,
          200,
        );
        expect(
          fixture.installments.schedulesFor('contract-1').single.status,
          InstallmentScheduleStatus.skipped,
        );
      },
    );

    test(
      'schedule patch batch is rejected without partial persistence',
      () async {
        final fixture = _Fixture();
        fixture.installments.putContract(_contract(id: 'contract-1'));
        fixture.installments.putSchedules('contract-1', [
          _schedule(
            id: 'schedule-1',
            contractId: 'contract-1',
            periodNo: 1,
            principal: const Money(minorUnits: 5000, currency: Currency.cny),
          ),
          _schedule(
            id: 'schedule-2',
            contractId: 'contract-1',
            periodNo: 2,
            principal: const Money(minorUnits: 5000, currency: Currency.cny),
            status: InstallmentScheduleStatus.skipped,
          ),
        ]);

        await expectLater(
          fixture.editing.updateContract(
            const UpdateContractCommand(
              contractId: 'contract-1',
              schedulePatches: [
                SchedulePendingPatch(
                  periodNo: 1,
                  expectedPrincipal: Money(
                    minorUnits: 6000,
                    currency: Currency.cny,
                  ),
                ),
                SchedulePendingPatch(
                  periodNo: 99,
                  expectedPrincipal: Money(
                    minorUnits: 4000,
                    currency: Currency.cny,
                  ),
                ),
              ],
            ),
          ),
          throwsA(
            isA<BusinessException>().having(
              (exception) => exception.code,
              'code',
              CreditErrorCode.scheduleNotFound.code,
            ),
          ),
        );
        expect(
          fixture.installments
              .schedulesFor('contract-1')
              .first
              .expectedPrincipal,
          const Money(minorUnits: 5000, currency: Currency.cny),
        );
      },
    );

    test('skips and restores pending schedules', () async {
      final fixture = _Fixture();
      fixture.installments.putContract(_contract(id: 'contract-1'));
      fixture.installments.putSchedules('contract-1', [
        _schedule(id: 'schedule-1', contractId: 'contract-1', periodNo: 1),
      ]);

      await fixture.planService.skipSchedule(
        const SkipInstallmentScheduleCommand(
          contractId: 'contract-1',
          scheduleId: 'schedule-1',
        ),
      );
      expect(
        fixture.installments.schedulesFor('contract-1').single.status,
        InstallmentScheduleStatus.skipped,
      );

      await fixture.planService.restoreSchedule(
        const RestoreInstallmentScheduleCommand(
          contractId: 'contract-1',
          scheduleId: 'schedule-1',
        ),
      );
      expect(
        fixture.installments.schedulesFor('contract-1').single.status,
        InstallmentScheduleStatus.pending,
      );
    });

    test(
      'deletes source transaction but rejects contracts with prepayments',
      () async {
        final fixture = _Fixture();
        fixture.installments
          ..putContract(_contract(id: 'with-tx', sourceRefId: 'tx-borrowing'))
          ..putContract(_contract(id: 'with-repayment'))
          ..putContract(_contract(id: 'deletable'));
        fixture.repayments.putRepayment(
          Repayment(
            id: 'repayment-1',
            repaymentType: RepaymentType.prepayment,
            targetType: RepaymentTargetType.contract,
            targetId: 'with-repayment',
            transactionId: 'tx-repay',
            repaymentDate: DateTime(2026, 1, 1),
            items: [
              RepaymentItem(
                id: 'repayment-item-1',
                repaymentId: 'repayment-1',
                allocated: const RepaymentAmountBreakdown(
                  principal: Money(minorUnits: 1000, currency: Currency.cny),
                  interest: Money(minorUnits: 0, currency: Currency.cny),
                  fee: Money(minorUnits: 0, currency: Currency.cny),
                  discount: Money(minorUnits: 0, currency: Currency.cny),
                ),
                createdAt: DateTime(2026, 6, 1),
              ),
            ],
            createdAt: DateTime(2026, 6, 1),
          ),
        );

        await fixture.disbursement.delete(
          const DeleteInstallmentCommand(contractId: 'with-tx'),
        );
        await expectLater(
          fixture.disbursement.delete(
            const DeleteInstallmentCommand(contractId: 'with-repayment'),
          ),
          throwsA(isA<BusinessException>()),
        );
        await fixture.disbursement.delete(
          const DeleteInstallmentCommand(contractId: 'deletable'),
        );

        expect(fixture.installments.contracts.containsKey('with-tx'), false);
        expect(fixture.ledger.deletedTransactionIds, ['tx-borrowing']);
        expect(
          fixture.installments.contracts.containsKey('with-repayment'),
          true,
        );
        expect(fixture.installments.contracts.containsKey('deletable'), false);
      },
    );
  });
}

CreateDisbursementInstallmentCommand _createDisbursementCommand({
  String liabilityAccountId = 'loan-liability',
  String? disbursementAccountId,
  DateTime? borrowingDate,
  DateTime? firstRepaymentDate,
  DateTime? lastRepaymentDate,
}) {
  return CreateDisbursementInstallmentCommand(
    bookingRates: testBookingRates(),
    liabilityAccountId: liabilityAccountId,
    disbursementAccountId: disbursementAccountId,
    principal: const Money(minorUnits: 120000, currency: Currency.cny),
    borrowingAt: borrowingDate ?? DateTime(2026, 6, 1),
    stageTerms: InstallmentContractTerms.singleStage(
      id: 'stage-1',
      totalPeriods: 2,
      firstDate: firstRepaymentDate ?? DateTime(2026, 7, 10),
      lastDate: lastRepaymentDate ?? DateTime(2026, 9, 10),
      method: InstallmentRepaymentMethod.equalPrincipal,
      feeMinor: 1200,
      accrual: InterestAccrualMethod.daily,
      currency: Currency.cny,
    ),
  );
}

InstallmentContract _contract({
  required String id,
  Money principal = const Money(minorUnits: 120000, currency: Currency.cny),
  int totalPeriods = 2,
  int totalFeeMinor = 0,
  InstallmentRepaymentMethod repaymentMethod =
      InstallmentRepaymentMethod.equalPrincipal,
  InstallmentContractStatus status = InstallmentContractStatus.active,
  String? sourceRefId,
}) {
  return InstallmentContract(
    id: id,
    liabilityAccountId: 'loan-liability',
    installmentType: InstallmentType.disbursement,
    sourceRefId: sourceRefId,
    principal: principal,
    borrowingDate: DateTime(2026, 6, 1),
    status: status,
    createdAt: DateTime(2026, 6, 1),
    stageTerms: InstallmentContractTerms.singleStage(
      id: '$id:stage:1',
      totalPeriods: totalPeriods,
      firstDate: DateTime(2026, 7, 10),
      lastDate: DateTime(2026, 9, 10),
      method: repaymentMethod,
      accrual: InterestAccrualMethod.daily,
      feeMinor: totalFeeMinor,
      currency: Currency.cny,
    ),
  );
}

InstallmentContract _purchaseContract({required String id, int? ratePpm}) {
  return InstallmentContract(
    id: id,
    liabilityAccountId: 'credit-liability',
    installmentType: InstallmentType.purchase,
    sourceRefId: 'purchase-tx',
    principal: const Money(minorUnits: 120000, currency: Currency.cny),
    borrowingDate: DateTime(2026, 6, 1),
    status: InstallmentContractStatus.active,
    createdAt: DateTime(2026, 6, 1),
    stageTerms: InstallmentContractTerms.singleStage(
      id: '$id:stage:1',
      totalPeriods: 2,
      firstDate: DateTime(2026, 7, 10),
      lastDate: DateTime(2026, 8, 10),
      method: InstallmentRepaymentMethod.equalPrincipal,
      accrual: InterestAccrualMethod.daily,
      ratePeriod: ratePpm == null ? null : InterestRatePeriod.annual,
      ratePpm: ratePpm,
      currency: Currency.cny,
    ),
  );
}

InstallmentSchedule _schedule({
  required String id,
  required String contractId,
  required int periodNo,
  InstallmentScheduleStatus status = InstallmentScheduleStatus.pending,
  Money principal = const Money(minorUnits: 5000, currency: Currency.cny),
  Money interest = const Money(minorUnits: 50, currency: Currency.cny),
  Money? fee,
  DateTime? date,
}) {
  return InstallmentSchedule(
    id: id,
    contractId: contractId,
    periodNo: periodNo,
    expectedRepaymentDate: date ?? DateTime(2026, 6 + periodNo, 10),
    expectedPrincipal: principal,
    expectedInterest: interest,
    expectedFee: fee ?? Money.zero(Currency.cny),
    status: status,
    createdAt: DateTime(2026, 6, 1),
  );
}

class _Fixture {
  final installments = _FakeInstallmentRepository();
  final repayments = _FakeRepaymentRepository();
  final bills = _FakeBillRepository();
  final creditAccounts = _FakeCreditAccountRepository();
  final refundReductions = _FakeRefundReductionRepository();
  final posting = _FakePostingService();
  final edit = _FakeEditService();
  final update = _FakeUpdateService();
  final query = _FakeTransactionQueryService();
  late final ledger = _FakeCreditLedgerPort(
    posting: posting,
    edit: edit,
    update: update,
  );

  late final InstallmentContractAppService service =
      InstallmentContractAppServiceImpl(
        repository: installments,
        bills: bills,
        ledger: ledger,
        repayments: repayments,
        transactionRunner: const _ImmediateRunner(),
      );

  late final DisbursementInstallmentAppService disbursement =
      DisbursementInstallmentAppServiceImpl(
        installments: installments,
        bills: bills,
        repayments: repayments,
        ledger: ledger,
        runner: const _ImmediateRunner(),
        idGenerator: SequentialIdGenerator(prefix: 'disbursement-test'),
      );

  late final InstallmentPlanAppService planService = InstallmentPlanAppService(
    installments: installments,
    repayments: repayments,
    bills: bills,
    refundReductions: refundReductions,
    runner: const _ImmediateRunner(),
    idGenerator: SequentialIdGenerator(prefix: 'plan-test'),
  );
  late final ConsumptionInstallmentAppService consumption =
      ConsumptionInstallmentAppServiceImpl(
        installments: installments,
        creditAccounts: creditAccounts,
        refundReductions: refundReductions,
        bills: bills,
        repayments: repayments,
        ledger: ledger,
        plans: planService,
        runner: const _ImmediateRunner(),
        idGenerator: SequentialIdGenerator(prefix: 'refund-test'),
      );
  late final InstallmentContractEditAppService editing =
      InstallmentContractEditAppServiceImpl(
        contracts: service,
        plans: planService,
        runner: const _ImmediateRunner(),
      );
}

class _FakeBillRepository implements BillRepository {
  final bills = <String, Bill>{};

  @override
  Future<Bill?> findBill(String billId) async => bills[billId];

  @override
  Future<Bill?> findByAccountAndPeriod(
    String accountId,
    BillPeriod period,
  ) async {
    return bills.values
        .where((bill) => bill.accountId == accountId && bill.period == period)
        .firstOrNull;
  }

  @override
  Future<bool> hasUnsettledItems(String accountId) async => false;

  @override
  Future<List<Bill>> listBillsByAccount(String accountId) async {
    return bills.values.where((bill) => bill.accountId == accountId).toList();
  }

  @override
  Future<void> replaceBillItems(String billId, List<BillItem> items) async {
    final bill = bills[billId];
    if (bill == null) return;
    if (bill.status == BillStatus.open) {
      bill.refreshOpenProjection(window: bill.window!, sourceItems: items);
    } else {
      bill.synchronizeBilledItems(items);
    }
  }

  @override
  Future<Bill> saveBill(Bill bill) async {
    bills[bill.id] = bill;
    return bill;
  }

  @override
  Future<void> updateBill(Bill bill) async {
    bills[bill.id] = bill;
  }

  @override
  Future<void> deleteBill(String billId) async {
    bills.remove(billId);
  }
}

class _ImmediateRunner implements TransactionRunner {
  const _ImmediateRunner();

  @override
  Future<T> run<T>(Future<T> Function() body) => body();
}

class _FakeCreditAccountRepository implements CreditAccountRepository {
  final accounts = <String, CreditLiabilityAccount>{};

  @override
  Future<CreditLiabilityAccount?> findByAccountId(String accountId) async {
    return accounts[accountId];
  }

  @override
  Future<List<CreditLiabilityAccount>> listAll() async =>
      accounts.values.toList();

  @override
  Stream<Map<String, CreditLiabilityAccount>> watchByAccountId() {
    return Stream.value(accounts);
  }

  @override
  Future<void> insert(CreditLiabilityAccountDraft draft) async {
    accounts[draft.accountId] = CreditLiabilityAccount(
      id: draft.id,
      accountId: draft.accountId,
      kind: draft.kind,
      creditLimit: draft.creditLimit,
      billingDay: draft.billingDay,
      repaymentDay: draft.repaymentDay,
      billingDayToNext: draft.billingDayToNext,
    );
  }

  @override
  Future<void> delete(String accountId) async {
    accounts.remove(accountId);
  }

  @override
  Future<void> update(
    String accountId,
    CreditLiabilityAccountPersistencePatch patch,
  ) async {}
}

class _FakeInstallmentRepository implements InstallmentRepository {
  final contracts = <String, InstallmentContract>{};
  final _schedules = <String, List<InstallmentSchedule>>{};

  void putContract(InstallmentContract contract) {
    contracts[contract.id] = contract;
  }

  void putSchedules(String contractId, List<InstallmentSchedule> schedules) {
    _schedules[contractId] = [...schedules];
    final contract = contracts[contractId];
    if (contract != null) {
      contracts[contractId] = _copyWithSchedules(contract, schedules);
    }
  }

  List<InstallmentSchedule> schedulesFor(String contractId) {
    return [...?_schedules[contractId]]
      ..sort((a, b) => a.periodNo.compareTo(b.periodNo));
  }

  @override
  Future<InstallmentContract?> findContract(String id) async => contracts[id];

  @override
  Future<List<InstallmentContract>> listContractsByLiabilityAccount(
    String liabilityAccountId,
  ) async {
    return contracts.values
        .where((contract) => contract.liabilityAccountId == liabilityAccountId)
        .toList();
  }

  @override
  Future<List<InstallmentSchedule>> listSchedules(String contractId) async {
    return schedulesFor(contractId);
  }

  @override
  Future<List<InstallmentSchedule>> listSchedulesByLiabilityAccount(
    String liabilityAccountId,
  ) async {
    final result = <InstallmentSchedule>[];
    for (final contract in contracts.values) {
      if (contract.liabilityAccountId == liabilityAccountId) {
        result.addAll(schedulesFor(contract.id));
      }
    }
    return result;
  }

  @override
  Future<InstallmentSchedule?> findSchedule(String scheduleId) async {
    for (final schedules in _schedules.values) {
      for (final schedule in schedules) {
        if (schedule.id == scheduleId) return schedule;
      }
    }
    return null;
  }

  @override
  Future<InstallmentContract?> findContractByDisbursementTransaction(
    String transactionId,
  ) async {
    for (final contract in contracts.values) {
      if (contract.sourceRefId == transactionId) return contract;
    }
    return null;
  }

  @override
  Future<void> insertAggregate(InstallmentContract contract) async {
    contracts[contract.id] = contract;
    _schedules[contract.id] = [...contract.schedules];
  }

  @override
  Future<void> saveAggregate(InstallmentContract contract) async {
    contracts[contract.id] = contract;
    _schedules[contract.id] = [...contract.schedules];
  }

  @override
  Future<void> deleteContract(String contractId) async {
    contracts.remove(contractId);
    _schedules.remove(contractId);
  }

  InstallmentContract _copyWithSchedules(
    InstallmentContract contract,
    List<InstallmentSchedule> schedules,
  ) {
    return InstallmentContract(
      id: contract.id,
      name: contract.name,
      liabilityAccountId: contract.liabilityAccountId,
      installmentType: contract.installmentType,
      sourceRefId: contract.sourceRefId,
      principal: contract.principal,
      borrowingDate: contract.borrowingDate,
      status: contract.status,
      note: contract.note,
      createdAt: contract.createdAt,
      stageTerms: contract.stageTerms,
      schedules: schedules,
      repricingConfigurations: contract.repricingConfigurations,
      repricings: contract.repricings,
      interestAdjustments: contract.interestAdjustments,
    );
  }
}

class _FakeRepaymentRepository implements RepaymentRepository {
  final repayments = <String, Repayment>{};
  final items = <String, List<RepaymentItem>>{};

  void putRepayment(Repayment repayment) {
    repayments[repayment.id] = repayment;
    items[repayment.id] = [...repayment.items];
  }

  @override
  Future<Repayment?> findRepayment(String repaymentId) async {
    return repayments[repaymentId];
  }

  @override
  Future<Repayment?> findByTransaction(String transactionId) async {
    for (final repayment in repayments.values) {
      if (repayment.transactionId == transactionId) {
        return repayment;
      }
    }
    return null;
  }

  @override
  Future<List<Repayment>> listByTarget(
    RepaymentTargetType targetType,
    String targetId,
  ) async {
    return repayments.values
        .where((r) => r.targetType == targetType && r.targetId == targetId)
        .toList();
  }

  @override
  Future<List<Repayment>> listByContract(String contractId) async {
    return repayments.values
        .where(
          (repayment) =>
              repayment.targetType == RepaymentTargetType.contract &&
              repayment.targetId == contractId,
        )
        .toList();
  }

  @override
  Future<List<RepaymentItem>> listItems(String repaymentId) async {
    return [...?items[repaymentId]];
  }

  @override
  Future<List<RepaymentItem>> listItemsByBillItem(String billItemId) async {
    return [
      for (final repaymentItems in items.values)
        for (final item in repaymentItems)
          if (item.billItemId == billItemId) item,
    ];
  }

  @override
  Future<Map<String, RepaymentAmountBreakdown>> aggregateItemsByBillItemIds(
    Iterable<String> billItemIds,
  ) async {
    final result = <String, RepaymentAmountBreakdown>{};
    for (final billItemId in billItemIds.toSet()) {
      final allocations = await listItemsByBillItem(billItemId);
      if (allocations.isEmpty) continue;
      result[billItemId] = allocations.fold(
        const RepaymentAmountBreakdown(
          principal: Money(minorUnits: 0, currency: Currency.cny),
          interest: Money(minorUnits: 0, currency: Currency.cny),
          fee: Money(minorUnits: 0, currency: Currency.cny),
          discount: Money(minorUnits: 0, currency: Currency.cny),
        ),
        (sum, item) => sum + item.allocated,
      );
    }
    return result;
  }

  @override
  Future<void> saveRepayment(Repayment repayment) async {
    putRepayment(repayment);
  }

  @override
  Future<void> updateRepayment(Repayment repayment) async {
    putRepayment(repayment);
  }

  @override
  Future<void> deleteRepayment(String repaymentId) async {
    repayments.remove(repaymentId);
    items.remove(repaymentId);
  }
}

class _FakeRefundReductionRepository
    implements InstallmentRefundReductionRepository {
  final reductions = <String, InstallmentRefundReduction>{};

  InstallmentRefundReduction? byTransaction(String transactionId) {
    for (final reduction in reductions.values) {
      if (reduction.refundTransactionId == transactionId) return reduction;
    }
    return null;
  }

  @override
  Future<List<InstallmentRefundReduction>> listByContract(
    String contractId,
  ) async => reductions.values
      .where((reduction) => reduction.contractId == contractId)
      .toList();

  @override
  Future<InstallmentRefundReduction?> findByRefundTransaction(
    String refundTransactionId,
  ) async => byTransaction(refundTransactionId);

  @override
  Future<void> save(InstallmentRefundReduction reduction) async {
    reductions[reduction.id] = reduction;
  }

  @override
  Future<void> deleteByRefundTransaction(String refundTransactionId) async {
    reductions.removeWhere(
      (_, reduction) => reduction.refundTransactionId == refundTransactionId,
    );
  }

  @override
  Future<void> deleteByContract(String contractId) async {
    reductions.removeWhere(
      (_, reduction) => reduction.contractId == contractId,
    );
  }
}

class _FakePostingService implements TransactionPostingAppService {
  final borrowingCommands = <CreateBorrowingCommand>[];
  final expenseCommands = <CreateExpenseCommand>[];

  @override
  Future<PostedTransactionResult> createExpense(
    CreateExpenseCommand command,
  ) async {
    expenseCommands.add(command);
    return PostedTransactionResult(
      transactionId: 'tx-expense-${expenseCommands.length}',
    );
  }

  @override
  Future<PostedTransactionResult> createBorrowing(
    CreateBorrowingCommand command,
  ) async {
    borrowingCommands.add(command);
    final id = 'tx-borrowing-${borrowingCommands.length}';
    return PostedTransactionResult(transactionId: id);
  }

  @override
  Future<PostedTransactionResult> createRepayment(
    CreateRepaymentCommand command,
  ) async {
    return const PostedTransactionResult(transactionId: 'tx-repay');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCreditLedgerPort implements CreditLedgerPort {
  _FakeCreditLedgerPort({
    required _FakePostingService posting,
    required _FakeEditService edit,
    required _FakeUpdateService update,
  }) : _posting = posting,
       _edit = edit,
       _update = update;

  final _FakePostingService _posting;
  final _FakeEditService _edit;
  final _FakeUpdateService _update;
  final deletedTransactionIds = <String>[];
  final refundCommands = <CreditLedgerPostRefundCommand>[];
  final editRefundCommands = <CreditLedgerEditRefundCommand>[];

  @override
  Future<CreditLedgerPostedTransaction> postExpense(
    CreditLedgerPostExpenseCommand command,
  ) async {
    final result = await _posting.createExpense(
      CreateExpenseCommand(
        bookingRates: testBookingRates(),
        amount: command.amount,
        categoryAllocations: [
          for (final allocation in command.categoryAllocations)
            AccountAmountAllocation(
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
        ],
        settlementAllocations: [
          for (final allocation in command.settlementAllocations)
            AccountAmountAllocation(
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
        ],
        occurredAt: command.occurredAt,
        postedAt: command.postedAt,
        counterpartyId: command.counterpartyId,
        note: command.note,
        isExcludedFromStats: command.isExcludedFromStats,
        isExcludedFromBudget: command.isExcludedFromBudget,
        tagIds: command.tagIds,
        ownership: command.ownership == null
            ? null
            : TransactionOwnership(
                ownerType: command.ownership!.ownerType,
                ownerId: command.ownership!.ownerId,
              ),
      ),
    );
    return CreditLedgerPostedTransaction(transactionId: result.transactionId);
  }

  @override
  Future<CreditLedgerPostedTransaction> postRefund(
    CreditLedgerPostRefundCommand command,
  ) async {
    refundCommands.add(command);
    return CreditLedgerPostedTransaction(
      transactionId: 'tx-refund-${refundCommands.length}',
    );
  }

  @override
  Future<CreditLedgerPostedTransaction> editRefund(
    CreditLedgerEditRefundCommand command,
  ) async {
    editRefundCommands.add(command);
    return CreditLedgerPostedTransaction(transactionId: command.transactionId);
  }

  @override
  Future<CreditLedgerPostedTransaction> postBorrowing(
    CreditLedgerPostBorrowingCommand command,
  ) async {
    final result = await _posting.createBorrowing(
      CreateBorrowingCommand(
        bookingRates: testBookingRates(),
        amount: command.amount,
        liabilityAccountId: command.liabilityAccountId,
        receiveAccountId: command.receiveAccountId,
        occurredAt: command.occurredAt,
        counterpartyId: command.counterpartyId,
        note: command.note,
      ),
    );
    return CreditLedgerPostedTransaction(transactionId: result.transactionId);
  }

  @override
  Future<void> updateOwnership({
    required String transactionId,
    required CreditLedgerOwnership ownership,
  }) {
    return _update.updateOwnership(
      UpdateTransactionOwnershipCommand(
        transactionId: transactionId,
        ownership: TransactionOwnership(
          ownerType: ownership.ownerType,
          ownerId: ownership.ownerId,
        ),
      ),
    );
  }

  @override
  Future<void> editBorrowing(CreditLedgerEditBorrowingCommand command) {
    return _edit.editBorrowing(
      EditBorrowingCommand(
        transactionId: command.transactionId,
        receiveAccountId: command.receiveAccountId,
        occurredAt: command.occurredAt,
      ),
    );
  }

  @override
  Future<CreditLedgerPostedTransaction> editRepayment(
    CreditLedgerEditRepaymentCommand command,
  ) async {
    final result = await _edit.editRepayment(
      EditRepaymentCommand(
        transactionId: command.transactionId,
        paidFromAccountId: command.paidFromAccountId,
        occurredAt: command.occurredAt,
      ),
    );
    return CreditLedgerPostedTransaction(transactionId: result.transactionId);
  }

  @override
  Future<void> updateBasicInfo(CreditLedgerUpdateBasicInfoCommand command) {
    return _update.updateBasicInfo(
      UpdateTransactionBasicInfoCommand(
        transactionId: command.transactionId,
        occurredAt: command.occurredAt,
        note: command.note,
      ),
    );
  }

  @override
  Future<CreditLedgerAccountSnapshot?> findAccount(String accountId) async {
    return CreditLedgerAccountSnapshot(
      id: accountId,
      balance: Money.zero(Currency.cny),
      isArchived: false,
      kind: accountId == 'credit-liability'
          ? CreditLedgerAccountKind.liability
          : CreditLedgerAccountKind.asset,
    );
  }

  @override
  Future<CreditLedgerTransactionSnapshot?> findParentTransaction(
    String transactionId,
  ) async {
    return CreditLedgerTransactionSnapshot(
      transactionId: transactionId,
      occurredAt: DateTime(2026, 6, 1),
    );
  }

  @override
  Future<CreditLedgerRepaymentSnapshot?> findRepaymentTransaction(
    String transactionId,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteTransaction(String transactionId) async {
    deletedTransactionIds.add(transactionId);
  }

  @override
  Future<CreditLedgerPostedTransaction> postRepayment(
    CreditLedgerPostRepaymentCommand command,
  ) {
    throw UnimplementedError();
  }
}

class _FakeEditService implements TransactionEditAppService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUpdateService implements TransactionUpdateAppService {
  final ownershipCommands = <UpdateTransactionOwnershipCommand>[];

  @override
  Future<PostedTransactionResult> updateOwnership(
    UpdateTransactionOwnershipCommand command,
  ) async {
    ownershipCommands.add(command);
    return PostedTransactionResult(transactionId: command.transactionId);
  }

  @override
  Future<PostedTransactionResult> updateBasicInfo(
    UpdateTransactionBasicInfoCommand command,
  ) async {
    return PostedTransactionResult(transactionId: command.transactionId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTransactionQueryService implements TransactionQueryService {
  @override
  Future<int> getLineAmountSum({
    required Iterable<String> transactionIds,
    required TransactionRole role,
  }) async {
    return 0;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
