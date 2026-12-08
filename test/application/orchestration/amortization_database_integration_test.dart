import '../../helper/booking_context_fixtures.dart';
import '../../helper/backup_workflow.dart';
import '../../helper/fake_book_repository.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/application/ledger/transaction/command/transaction_edit_app_service.dart';
import 'package:smartflow/application/ledger/transaction/command/transaction_ledger_writer.dart';
import 'package:smartflow/application/ledger/transaction/command/transaction_posting_app_service.dart';
import 'package:smartflow/application/orchestration/amortization/command/amortization_command.dart';
import 'package:smartflow/application/orchestration/amortization/command/amortization_plan_app_service.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/domain/ledger/entity/account.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/domain/ledger/valobj/transaction_ownership.dart';
import 'package:smartflow/domain/orchestration/entity/amortization_plan.dart';
import 'package:smartflow/domain/orchestration/port/amortization_ledger_port.dart';
import 'package:smartflow/domain/orchestration/valobj/amortization_enums.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_account_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_posting_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_system_account_resolver.dart';
import 'package:smartflow/infrastructure/orchestration/amortization_ledger_port.dart';
import 'package:smartflow/infrastructure/orchestration/repository/drift_amortization_repository.dart';

import '../../helper/fake_counterparty_repository.dart';
import '../../helper/fake_transaction_tag_repository.dart';
import '../../helper/sequential_id_generator.dart';
import '../../helper/test_app_database.dart';

void main() {
  for (final kind in AmortizationKind.values) {
    test(
      '$kind uses original recognition and independent refund rates',
      () async {
        final fixture = await _Fixture.create();
        addTearDown(fixture.close);
        final prepaid = kind == AmortizationKind.prepaidExpense;
        final category = prepaid ? 'rent-expense' : 'rent-income';
        final unit = Currency.usd;
        Money usd(int minor) => Money(minorUnits: minor, currency: unit);
        List<AccountAmountAllocation> split(String id, int minor) =>
            singleAllocation(accountId: id, amount: usd(minor));
        BookingRates rates(String rate) =>
            BookingRates(Currency.cny, {unit: BookingRates.decodeRate(rate)});
        final transactions = DriftPostingRepository(
          fixture.database,
          baseCurrency: Currency.cny,
        );
        Future<void> verify(String id, int minor, int baseMinor) async {
          final transaction = (await transactions.findCompleteById(id))!;
          expect(transaction.primaryAmount, usd(minor));
          expect(transaction.baseAmount, _money(baseMinor));
        }

        for (final account in [
          _account(
            'fund-usd',
            AccountType.asset,
            AccountSubtype.fund,
            'ledger.fund',
          ),
          _account(
            'def-usd',
            prepaid ? AccountType.asset : AccountType.liability,
            prepaid
                ? AccountSubtype.prepaidExpense
                : AccountSubtype.deferredIncome,
            prepaid ? 'ledger.prepaidExpense' : 'ledger.deferredIncome',
          ),
        ]) {
          account.balance = usd(0);
          await fixture.accounts.create(account);
        }
        final id = await fixture.service.createPlan(
          CreateAmortizationPlanCommand(
            kind: kind,
            total: usd(3000),
            bookingRates: rates('7'),
            fundingAllocations: split('fund-usd', 3000),
            deferralAccountId: 'def-usd',
            recognitionAllocations: split(category, 3000),
            firstRecognitionAt: DateTime(2026, 2, 1),
            cadenceUnit: AmortizationCadenceUnit.monthly,
            cadenceInterval: 1,
            recognitionCount: 3,
            occurredAt: DateTime(2026, 1, 1),
          ),
        );
        await fixture.service.generateDue(DateTime(2026, 2, 1));
        final first = (await fixture.repository.findById(
          id,
        ))!.periods.first.transactionId!;
        await verify(first, 1000, 7000);
        CreateAmortizationRefundCommand refund(BookingRates quote) =>
            CreateAmortizationRefundCommand(
              planId: id,
              bookingRates: quote,
              categoryAllocations: split(category, 1000),
              settlementAllocations: split('fund-usd', 1000),
              occurredAt: DateTime(2026, 2, 2),
            );
        final count = await _ownerTransactionCount(fixture.database, id);
        await expectLater(
          fixture.service.refund(refund(BookingRates.baseOnly(Currency.cny))),
          throwsA(anyOf(isA<ArgumentError>(), isA<BusinessException>())),
        );
        expect(await _ownerTransactionCount(fixture.database, id), count);
        final result = await fixture.service.refund(refund(rates('36/5')));
        await verify(result.refundTransactionId, 1000, 7200);
        final plan = (await fixture.repository.findById(id))!;
        expect(plan.netAmount, usd(2000));
        expect(plan.periods.first.transactionId, first);
        await verify(first, 666, 4662);
        final returned = split(category, 500),
            settlement = split('fund-usd', 500);
        await expectLater(
          fixture.service.terminate(
            TerminateAmortizationPlanCommand(
              planId: id,
              terminatedAt: DateTime(2026, 2, 3),
              categoryReturnAllocations: returned,
              settlementAllocations: settlement,
            ),
          ),
          throwsA(isA<BusinessException>()),
        );
        expect((await fixture.repository.findById(id))!.termination, isNull);
        expect(await fixture.balance('def-usd'), usd(1334));
        final end = await fixture.service.terminate(
          TerminateAmortizationPlanCommand(
            planId: id,
            terminatedAt: DateTime(2026, 2, 3),
            categoryReturnAllocations: returned,
            settlementAllocations: settlement,
            returnBookingRates: rates('37/5'),
          ),
        );
        await verify(end.returnTransactionId!, 500, 3700);
        await verify(end.recognitionTransactionId!, 834, 5838);
        final closed = (await fixture.repository.findById(id))!;
        final edited = await fixture.service.editTermination(
          EditAmortizationTerminationCommand(
            planId: id,
            terminationId: closed.termination!.id,
            terminatedAt: DateTime(2026, 2, 4),
            categoryReturnAllocations: split(category, 400),
            settlementAllocations: split('fund-usd', 400),
          ),
        );
        await verify(edited.returnTransactionId!, 400, 2960);
        await verify(edited.recognitionTransactionId!, 934, 6538);
        expect(await fixture.balance('def-usd'), usd(0));

        final withReturn = (await fixture.repository.findById(id))!;
        final withoutReturn = await fixture.service.editTermination(
          EditAmortizationTerminationCommand(
            planId: id,
            terminationId: withReturn.termination!.id,
            terminatedAt: DateTime(2026, 2, 4),
            categoryReturnAllocations: const [],
            settlementAllocations: const [],
          ),
        );
        expect(withoutReturn.returnTransactionId, isNull);
        await verify(withoutReturn.recognitionTransactionId!, 1334, 9338);
        expect(await fixture.balance('def-usd'), usd(0));

        final zeroReturnPlan = (await fixture.repository.findById(id))!;
        EditAmortizationTerminationCommand addReturn([BookingRates? quote]) =>
            EditAmortizationTerminationCommand(
              returnBookingRates: quote,
              planId: id,
              terminationId: zeroReturnPlan.termination!.id,
              terminatedAt: DateTime(2026, 2, 4),
              categoryReturnAllocations: returned,
              settlementAllocations: settlement,
            );
        await expectLater(
          fixture.service.editTermination(addReturn()),
          throwsA(isA<BusinessException>()),
        );
        await expectLater(
          fixture.service.editTermination(
            addReturn(BookingRates.baseOnly(Currency.cny)),
          ),
          throwsA(anyOf(isA<ArgumentError>(), isA<BusinessException>())),
        );
        expect(
          (await fixture.repository.findById(id))!.termination!.id,
          zeroReturnPlan.termination!.id,
        );
        await verify(withoutReturn.recognitionTransactionId!, 1334, 9338);
        expect(await fixture.balance('def-usd'), usd(0));
        final newReturn = await fixture.service.editTermination(
          addReturn(rates('38/5')),
        );
        await verify(newReturn.returnTransactionId!, 500, 3800);
        await verify(newReturn.recognitionTransactionId!, 834, 5838);
        expect(await fixture.balance('def-usd'), usd(0));

        final beforeDelete = (await fixture.repository.findById(id))!;
        await fixture.service.deleteTermination(
          DeleteAmortizationTerminationCommand(
            planId: id,
            terminationId: beforeDelete.termination!.id,
            now: DateTime(2026, 2, 4),
          ),
        );
        final zeroReturn = await fixture.service.terminate(
          TerminateAmortizationPlanCommand(
            planId: id,
            terminatedAt: DateTime(2026, 2, 4),
            categoryReturnAllocations: const [],
            settlementAllocations: const [],
          ),
        );
        expect(zeroReturn.returnTransactionId, isNull);
        await verify(zeroReturn.recognitionTransactionId!, 1334, 9338);
        expect(await fixture.balance('def-usd'), usd(0));
      },
    );
  }
  test('prepaid and deferred plans post real balanced ledger facts', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.close);

    final prepaidId = await fixture.service.createPlan(
      CreateAmortizationPlanCommand(
        bookingRates: testBookingRates(),
        kind: AmortizationKind.prepaidExpense,
        total: _money(300000),
        fundingAllocations: const [
          AccountAmountAllocation(
            accountId: 'fund',
            amount: Money(minorUnits: 100000, currency: Currency.cny),
          ),
          AccountAmountAllocation(
            accountId: 'fund-2',
            amount: Money(minorUnits: 200000, currency: Currency.cny),
          ),
        ],
        deferralAccountId: 'prepaid',
        recognitionAllocations: const [
          AccountAmountAllocation(
            accountId: 'rent-expense',
            amount: Money(minorUnits: 200000, currency: Currency.cny),
          ),
          AccountAmountAllocation(
            accountId: 'utilities-expense',
            amount: Money(minorUnits: 100000, currency: Currency.cny),
          ),
        ],
        firstRecognitionAt: DateTime(2026, 1, 31),
        cadenceUnit: AmortizationCadenceUnit.monthly,
        cadenceInterval: 1,
        recognitionCount: 3,
        occurredAt: DateTime(2026, 1, 1),
      ),
    );
    await fixture.service.generateDue(DateTime(2026, 1, 31));

    expect(await fixture.balance('fund'), _money(-100000));
    expect(await fixture.balance('fund-2'), _money(-200000));
    expect(await fixture.balance('prepaid'), _money(200000));
    expect(await fixture.balance('rent-expense'), _money(66667));
    expect(await fixture.balance('utilities-expense'), _money(33333));

    await fixture.service.terminate(
      TerminateAmortizationPlanCommand(
        returnBookingRates: testBookingRates(),
        planId: prepaidId,
        terminatedAt: DateTime(2026, 2, 15),
        categoryReturnAllocations: const [
          AccountAmountAllocation(
            accountId: 'rent-expense',
            amount: Money(minorUnits: 33333, currency: Currency.cny),
          ),
          AccountAmountAllocation(
            accountId: 'utilities-expense',
            amount: Money(minorUnits: 16667, currency: Currency.cny),
          ),
        ],
        settlementAllocations: singleAllocation(
          accountId: 'fund',
          amount: Money(minorUnits: 50000, currency: Currency.cny),
        ),
      ),
    );
    expect(await fixture.balance('prepaid'), _money(0));
    expect(await fixture.balance('fund'), _money(-50000));
    expect(await fixture.balance('fund-2'), _money(-200000));
    expect(await fixture.balance('rent-expense'), _money(166667));
    expect(await fixture.balance('utilities-expense'), _money(83333));

    await fixture.service.createPlan(
      CreateAmortizationPlanCommand(
        bookingRates: testBookingRates(),
        kind: AmortizationKind.deferredIncome,
        total: _money(300000),
        fundingAllocations: singleAllocation(
          accountId: 'fund',
          amount: _money(300000),
        ),
        deferralAccountId: 'deferred',
        recognitionAllocations: singleAllocation(
          accountId: 'rent-income',
          amount: _money(300000),
        ),
        firstRecognitionAt: DateTime(2026, 3, 31),
        cadenceUnit: AmortizationCadenceUnit.monthly,
        cadenceInterval: 1,
        recognitionCount: 3,
        occurredAt: DateTime(2026, 3, 1),
      ),
    );
    await fixture.service.generateDue(DateTime(2026, 3, 31));

    expect(await fixture.balance('fund'), _money(250000));
    expect(await fixture.balance('deferred'), _money(200000));
    expect(await fixture.balance('rent-income'), _money(100000));

    final backupDirectory = await Directory.systemTemp.createTemp(
      'smartflow_amortization_backup_',
    );
    addTearDown(() => backupDirectory.delete(recursive: true));
    final backup = BackupService(
      baseCurrency: Currency.cny,
      gateway: DriftBackupGateway(fixture.database, baseCurrency: Currency.cny),
      transactionRunner: DriftTransactionRunner(fixture.database),
    );
    final manifest = await writeBackup(backup, backupDirectory);
    final inspection = await readBackupContent(backupDirectory);
    expect(
      manifest.backupSchemaVersion,
      BackupManifest.currentBackupSchemaVersion,
    );
    expect(inspection.snapshot.rows('amortization_periods'), isNotEmpty);
    expect(inspection.snapshot.rows('amortization_allocations'), isNotEmpty);
  });

  test('prepaid plans can be funded by a credit settlement account', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.close);

    await fixture.service.createPlan(
      CreateAmortizationPlanCommand(
        bookingRates: testBookingRates(),
        kind: AmortizationKind.prepaidExpense,
        total: _money(120000),
        fundingAllocations: singleAllocation(
          accountId: 'credit',
          amount: _money(120000),
        ),
        deferralAccountId: 'prepaid',
        recognitionAllocations: singleAllocation(
          accountId: 'rent-expense',
          amount: _money(120000),
        ),
        firstRecognitionAt: DateTime(2026, 5, 31),
        cadenceUnit: AmortizationCadenceUnit.monthly,
        cadenceInterval: 1,
        recognitionCount: 12,
        occurredAt: DateTime(2026, 5, 1),
      ),
    );

    expect(await fixture.balance('prepaid'), _money(120000));
    expect(await fixture.balance('credit'), _money(120000));
  });

  test('creating a backfilled plan posts periods due by now', () async {
    final fixture = await _Fixture.create(now: DateTime(2026, 3, 15));
    addTearDown(fixture.close);

    final planId = await fixture.service.createPlan(_command());
    final plan = (await fixture.repository.findById(planId))!;

    expect(plan.postedPeriodCount, 2);
    expect(plan.periods[0].isPosted, isTrue);
    expect(plan.periods[1].isPosted, isTrue);
    expect(plan.periods[2].isPending, isTrue);
    expect(await fixture.balance('prepaid'), _money(10000));
    expect(await fixture.balance('rent-expense'), _money(20000));
  });

  test(
    'ledger failure rolls back the initial transfer and plan write',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.close);
      final service = AmortizationPlanAppServiceImpl(
        repository: fixture.repository,
        ledger: _FailingAfterTransferLedger(fixture.ledger),
        transactionRunner: fixture.runner,
        idGenerator: fixture.ids,
      );

      await expectLater(
        service.createPlan(_command()),
        throwsA(isA<StateError>()),
      );

      expect(
        await fixture.database.select(fixture.database.amortizationPlans).get(),
        isEmpty,
      );
      expect(
        await fixture.database.select(fixture.database.transactions).get(),
        isEmpty,
      );
      expect(
        await fixture.database.select(fixture.database.entries).get(),
        isEmpty,
      );
      expect(await fixture.balance('fund'), Money.zero(Currency.cny));
    },
  );

  test('outer failure after save rolls back ledger and plan writes', () async {
    final fixture = await _Fixture.create(now: DateTime(2026, 3, 15));
    addTearDown(fixture.close);
    final service = AmortizationPlanAppServiceImpl(
      repository: _FailAfterSaveRepository(fixture.database),
      ledger: fixture.ledger,
      transactionRunner: fixture.runner,
      idGenerator: fixture.ids,
      now: () => DateTime(2026, 3, 15),
    );

    await expectLater(
      service.createPlan(_command()),
      throwsA(isA<StateError>()),
    );

    expect(
      await fixture.database.select(fixture.database.amortizationPlans).get(),
      isEmpty,
    );
    expect(
      await fixture.database.select(fixture.database.transactions).get(),
      isEmpty,
    );
    expect(
      await fixture.database.select(fixture.database.entries).get(),
      isEmpty,
    );
    expect(await fixture.balance('fund'), Money.zero(Currency.cny));
  });

  test('generateDue is idempotent under overlapping calls', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.close);
    final planId = await fixture.service.createPlan(_command());

    final results = await Future.wait([
      fixture.service.generateDue(DateTime(2026, 4, 1)),
      fixture.service.generateDue(DateTime(2026, 4, 1)),
    ]);
    final firstCount = await _ownerTransactionCount(fixture.database, planId);
    final repeated = await fixture.service.generateDue(DateTime(2026, 4, 1));
    final secondCount = await _ownerTransactionCount(fixture.database, planId);

    expect(
      results.fold(0, (total, result) => total + result.generatedCount),
      3,
    );
    expect(firstCount, 4);
    expect(repeated.generatedCount, 0);
    expect(secondCount, firstCount);
  });

  test('failed refund edit restores transfer and period facts', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.close);
    final planId = await fixture.service.createPlan(_command());
    await fixture.service.generateDue(DateTime(2026, 1, 31));
    await fixture.service.refund(
      CreateAmortizationRefundCommand(
        bookingRates: testBookingRates(),
        planId: planId,
        categoryAllocations: singleAllocation(
          accountId: 'rent-expense',
          amount: _money(10000),
        ),
        settlementAllocations: singleAllocation(
          accountId: 'fund',
          amount: _money(10000),
        ),
        occurredAt: DateTime(2026, 2, 1),
      ),
    );
    final before = (await fixture.repository.findById(planId))!;
    final balancesBefore = (
      fund: await fixture.balance('fund'),
      prepaid: await fixture.balance('prepaid'),
      expense: await fixture.balance('rent-expense'),
    );
    final service = AmortizationPlanAppServiceImpl(
      repository: _FailAfterSaveRepository(fixture.database),
      ledger: fixture.ledger,
      transactionRunner: fixture.runner,
      idGenerator: fixture.ids,
    );

    await expectLater(
      service.editRefund(
        EditAmortizationRefundCommand(
          planId: planId,
          refundId: before.refunds.single.id,
          categoryAllocations: singleAllocation(
            accountId: 'rent-expense',
            amount: _money(15000),
          ),
          settlementAllocations: singleAllocation(
            accountId: 'fund',
            amount: _money(15000),
          ),
          now: DateTime(2026, 2, 1),
        ),
      ),
      throwsA(isA<StateError>()),
    );

    final after = (await fixture.repository.findById(planId))!;
    expect(after.refundedAmount, before.refundedAmount);
    expect(
      after.periods.first.categoryAllocations
          .map((allocation) => (allocation.accountId, allocation.amount))
          .toList(),
      before.periods.first.categoryAllocations
          .map((allocation) => (allocation.accountId, allocation.amount))
          .toList(),
    );
    expect(await fixture.balance('fund'), balancesBefore.fund);
    expect(await fixture.balance('prepaid'), balancesBefore.prepaid);
    expect(await fixture.balance('rent-expense'), balancesBefore.expense);
  });

  test(
    'failed termination deletion restores facts and catch-up writes',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.close);
      final planId = await fixture.service.createPlan(_command());
      await fixture.service.terminate(
        TerminateAmortizationPlanCommand(
          returnBookingRates: testBookingRates(),
          planId: planId,
          terminatedAt: DateTime(2026, 1, 31),
          categoryReturnAllocations: singleAllocation(
            accountId: 'rent-expense',
            amount: _money(5000),
          ),
          settlementAllocations: singleAllocation(
            accountId: 'fund',
            amount: _money(5000),
          ),
        ),
      );
      final balancesBefore = (
        fund: await fixture.balance('fund'),
        prepaid: await fixture.balance('prepaid'),
        expense: await fixture.balance('rent-expense'),
      );
      final transactionCount = await _ownerTransactionCount(
        fixture.database,
        planId,
      );
      final terminationId = (await fixture.repository.findById(
        planId,
      ))!.termination!.id;
      final service = AmortizationPlanAppServiceImpl(
        repository: _FailAfterSaveRepository(fixture.database),
        ledger: fixture.ledger,
        transactionRunner: fixture.runner,
        idGenerator: fixture.ids,
      );

      await expectLater(
        service.deleteTermination(
          DeleteAmortizationTerminationCommand(
            planId: planId,
            terminationId: terminationId,
            now: DateTime(2026, 4, 1),
          ),
        ),
        throwsA(isA<StateError>()),
      );

      final plan = (await fixture.repository.findById(planId))!;
      expect(plan.status, AmortizationStatus.terminated);
      expect(
        await _ownerTransactionCount(fixture.database, planId),
        transactionCount,
      );
      expect(await fixture.balance('fund'), balancesBefore.fund);
      expect(await fixture.balance('prepaid'), balancesBefore.prepaid);
      expect(await fixture.balance('rent-expense'), balancesBefore.expense);
    },
  );

  test(
    'failed plan delete restores transactions and projection rows',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.close);
      final planId = await fixture.service.createPlan(_command());
      await fixture.service.generateDue(DateTime(2026, 1, 31));
      final transactionCount = await _ownerTransactionCount(
        fixture.database,
        planId,
      );
      final service = AmortizationPlanAppServiceImpl(
        repository: _FailAfterDeleteRepository(fixture.database),
        ledger: fixture.ledger,
        transactionRunner: fixture.runner,
        idGenerator: fixture.ids,
      );

      await expectLater(
        service.deletePlan(DeleteAmortizationPlanCommand(planId: planId)),
        throwsA(isA<StateError>()),
      );

      expect(await fixture.repository.findById(planId), isNotNull);
      expect(
        await _ownerTransactionCount(fixture.database, planId),
        transactionCount,
      );
    },
  );

  test('editing a refund rewrites current balances', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.close);
    final planId = await fixture.service.createPlan(_command());
    await fixture.service.generateDue(DateTime(2026, 1, 31));
    await fixture.service.refund(
      CreateAmortizationRefundCommand(
        bookingRates: testBookingRates(),
        planId: planId,
        categoryAllocations: singleAllocation(
          accountId: 'rent-expense',
          amount: _money(10000),
        ),
        settlementAllocations: singleAllocation(
          accountId: 'fund',
          amount: _money(10000),
        ),
        occurredAt: DateTime(2026, 2, 1),
      ),
    );
    final plan = (await fixture.repository.findById(planId))!;

    await fixture.service.editRefund(
      EditAmortizationRefundCommand(
        planId: planId,
        refundId: plan.refunds.single.id,
        categoryAllocations: singleAllocation(
          accountId: 'rent-expense',
          amount: _money(15000),
        ),
        settlementAllocations: singleAllocation(
          accountId: 'fund',
          amount: _money(15000),
        ),
        now: DateTime(2026, 2, 1),
      ),
    );

    expect(await fixture.balance('fund'), _money(-15000));
    expect(await fixture.balance('prepaid'), _money(10000));
    expect(await fixture.balance('rent-expense'), _money(5000));
  });

  test('editing a plan rewrites initial and posted ledger facts', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.close);
    final planId = await fixture.service.createPlan(_command());
    await fixture.service.generateDue(DateTime(2026, 1, 31));

    await fixture.service.updatePlan(
      UpdateAmortizationPlanCommand(
        bookingRates: testBookingRates(),
        planId: planId,
        total: _money(60000),
        fundingAllocations: singleAllocation(
          accountId: 'fund-2',
          amount: _money(60000),
        ),
        deferralAccountId: 'prepaid',
        recognitionAllocations: singleAllocation(
          accountId: 'rent-expense',
          amount: _money(60000),
        ),
        firstRecognitionAt: DateTime(2026, 2, 28),
        cadenceUnit: AmortizationCadenceUnit.monthly,
        cadenceInterval: 1,
        recognitionCount: 2,
        occurredAt: DateTime(2026, 1, 2),
        now: DateTime(2026, 1, 31),
        note: const Patch<String?>.set('updated'),
        feeAmount: _money(500),
      ),
    );

    final plan = (await fixture.repository.findById(planId))!;
    expect(plan.originalAmount, _money(60000));
    expect(plan.periods, hasLength(2));
    expect(plan.postedPeriodCount, 1);
    expect(plan.periods.first.amount, _money(30000));
    expect(plan.periods.first.dueAt, DateTime(2026, 2, 28));
    final initialTransaction =
        await (fixture.database.select(fixture.database.transactions)
              ..where((table) => table.id.equals(plan.initialTransactionId)))
            .getSingle();
    expect(initialTransaction.ownerType, orchestrationAmortizationOwnerType);
    expect(initialTransaction.ownerId, planId);
    expect(await fixture.balance('fund'), _money(0));
    expect(await fixture.balance('fund-2'), _money(-60500));
    expect(await fixture.balance('prepaid'), _money(30000));
    expect(await fixture.balance('rent-expense'), _money(30000));
  });

  test('terminated plans reject edits but still allow deletion', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.close);
    final planId = await fixture.service.createPlan(_command());
    await fixture.service.terminate(
      TerminateAmortizationPlanCommand(
        returnBookingRates: testBookingRates(),
        planId: planId,
        terminatedAt: DateTime(2026, 1, 31),
        categoryReturnAllocations: const [],
        settlementAllocations: const [],
      ),
    );

    await expectLater(
      fixture.service.updatePlan(
        UpdateAmortizationPlanCommand(
          bookingRates: testBookingRates(),
          planId: planId,
          total: _money(30000),
          fundingAllocations: singleAllocation(
            accountId: 'fund',
            amount: _money(30000),
          ),
          deferralAccountId: 'prepaid',
          recognitionAllocations: singleAllocation(
            accountId: 'rent-expense',
            amount: _money(30000),
          ),
          firstRecognitionAt: DateTime(2026, 1, 31),
          cadenceUnit: AmortizationCadenceUnit.monthly,
          cadenceInterval: 1,
          recognitionCount: 3,
          occurredAt: DateTime(2026, 1, 1),
          now: DateTime(2026, 1, 31),
          note: const Patch<String?>.clear(),
        ),
      ),
      throwsA(isA<BusinessException>()),
    );

    await fixture.service.deletePlan(
      DeleteAmortizationPlanCommand(planId: planId),
    );
    expect(await fixture.repository.findById(planId), isNull);
  });

  test(
    'deleting a plan removes every projection and owner transaction',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.close);
      final planId = await fixture.service.createPlan(_command());
      await fixture.service.generateDue(DateTime(2026, 1, 31));

      await fixture.service.deletePlan(
        DeleteAmortizationPlanCommand(planId: planId),
      );

      expect(await fixture.repository.findById(planId), isNull);
      expect(await _ownerTransactionCount(fixture.database, planId), 0);
      expect(
        await fixture.database
            .select(fixture.database.amortizationPeriods)
            .get(),
        isEmpty,
      );
      expect(
        await fixture.database
            .select(fixture.database.amortizationAllocations)
            .get(),
        isEmpty,
      );
    },
  );
}

CreateAmortizationPlanCommand _command() {
  return CreateAmortizationPlanCommand(
    bookingRates: testBookingRates(),
    kind: AmortizationKind.prepaidExpense,
    total: _money(30000),
    fundingAllocations: singleAllocation(
      accountId: 'fund',
      amount: _money(30000),
    ),
    deferralAccountId: 'prepaid',
    recognitionAllocations: singleAllocation(
      accountId: 'rent-expense',
      amount: _money(30000),
    ),
    firstRecognitionAt: DateTime(2026, 1, 31),
    cadenceUnit: AmortizationCadenceUnit.monthly,
    cadenceInterval: 1,
    recognitionCount: 3,
    occurredAt: DateTime(2026, 1, 1),
  );
}

Future<int> _ownerTransactionCount(AppDatabase database, String planId) async {
  final rows = await (database.select(
    database.transactions,
  )..where((table) => table.ownerId.equals(planId))).get();
  return rows.length;
}

final class _FailingAfterTransferLedger implements AmortizationLedgerPort {
  @override
  Future<({String? bookId, BookingRates rates})> postingContext(String id) =>
      delegate.postingContext(id);
  _FailingAfterTransferLedger(this.delegate);

  final AmortizationLedgerPort delegate;

  @override
  Future<void> validatePlanAccounts({
    required AmortizationKind kind,
    required String deferralAccountId,
    required Iterable<String> categoryAccountIds,
  }) {
    return delegate.validatePlanAccounts(
      kind: kind,
      deferralAccountId: deferralAccountId,
      categoryAccountIds: categoryAccountIds,
    );
  }

  @override
  Future<String> postTransfer({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required List<AccountAmountAllocation> outgoingAllocations,
    required List<AccountAmountAllocation> incomingAllocations,
    required DateTime occurredAt,
    DateTime? postedAt,
    Money? feeAmount,
    String? counterpartyId,
    String? note,
    required TransactionOwnership ownership,
    required bool isExcludedFromStats,
    required bool isExcludedFromBudget,
    SourceKind sourceKind = SourceKind.manual,
    Set<String> tagIds = const {},
  }) async {
    await delegate.postTransfer(
      bookingRates: bookingRates,
      amount: amount,
      outgoingAllocations: outgoingAllocations,
      incomingAllocations: incomingAllocations,
      occurredAt: occurredAt,
      postedAt: postedAt,
      feeAmount: feeAmount,
      counterpartyId: counterpartyId,
      note: note,
      ownership: ownership,
      isExcludedFromStats: isExcludedFromStats,
      isExcludedFromBudget: isExcludedFromBudget,
      sourceKind: sourceKind,
      tagIds: tagIds,
    );
    throw StateError('Injected failure after ledger write.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _FailAfterSaveRepository extends DriftAmortizationRepository {
  const _FailAfterSaveRepository(super.database);

  @override
  Future<void> save(AmortizationPlan plan) async {
    await super.save(plan);
    throw StateError('Injected failure after repository write.');
  }
}

final class _FailAfterDeleteRepository extends DriftAmortizationRepository {
  const _FailAfterDeleteRepository(super.database);

  @override
  Future<void> deleteById(String id) async {
    await super.deleteById(id);
    throw StateError('Injected failure after repository delete.');
  }
}

class _Fixture {
  _Fixture._({
    required this.database,
    required this.accounts,
    required this.repository,
    required this.ledger,
    required this.runner,
    required this.ids,
    required this.service,
  });

  final AppDatabase database;
  final DriftAccountRepository accounts;
  final DriftAmortizationRepository repository;
  final LedgerAmortizationPort ledger;
  final DriftTransactionRunner runner;
  final SequentialIdGenerator ids;
  final AmortizationPlanAppServiceImpl service;

  static Future<_Fixture> create({DateTime? now}) async {
    final database = createTestDatabase();
    final accounts = DriftAccountRepository(database);
    for (final account in [
      _account('fund', AccountType.asset, AccountSubtype.fund, 'ledger.fund'),
      _account('fund-2', AccountType.asset, AccountSubtype.fund, 'ledger.fund'),
      _account(
        'credit',
        AccountType.liability,
        AccountSubtype.payable,
        'credit.credit',
      ),
      _account(
        'prepaid',
        AccountType.asset,
        AccountSubtype.prepaidExpense,
        'ledger.prepaidExpense',
      ),
      _account(
        'deferred',
        AccountType.liability,
        AccountSubtype.deferredIncome,
        'ledger.deferredIncome',
      ),
      _category('rent-expense', AccountType.expense, '房租支出'),
      _category('utilities-expense', AccountType.expense, '水电支出'),
      _category('rent-income', AccountType.income, '房租收入'),
    ]) {
      await accounts.create(account);
    }

    final transactions = DriftPostingRepository(
      database,
      baseCurrency: Currency.cny,
    );
    final runner = DriftTransactionRunner(database);
    final resolver = DriftSystemAccountResolver(database);
    final ids = SequentialIdGenerator(prefix: 'amortization');
    final writer = TransactionLedgerWriter(
      baseCurrency: Currency.cny,
      bookRepository: FakeBookRepository(),
      transactionRunner: runner,
      transactionRepository: transactions,
      transactionGroupRepository: transactions,
      accountRepository: accounts,
      transactionTagRepository: FakeTransactionTagRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
    );
    final posting = TransactionPostingAppServiceImpl(
      accountRepository: accounts,
      transactionGroupRepository: transactions,
      systemAccountResolver: resolver,
      ledgerWriter: writer,
      idGenerator: ids,
    );
    final editing = TransactionEditAppServiceImpl(
      accountRepository: accounts,
      transactionGroupRepository: transactions,
      systemAccountResolver: resolver,
      ledgerWriter: writer,
      idGenerator: ids,
    );
    final ledger = LedgerAmortizationPort(
      transactions: transactions,
      posting: posting,
      editing: editing,
      accounts: accounts,
    );
    final repository = DriftAmortizationRepository(database);
    final service = AmortizationPlanAppServiceImpl(
      repository: repository,
      ledger: ledger,
      transactionRunner: runner,
      idGenerator: ids,
      now: () => now ?? DateTime(2026, 1, 1),
    );
    return _Fixture._(
      database: database,
      accounts: accounts,
      repository: repository,
      ledger: ledger,
      runner: runner,
      ids: ids,
      service: service,
    );
  }

  Future<Money> balance(String accountId) async =>
      (await accounts.findById(accountId))!.balance;

  Future<void> close() => database.close();
}

Account _account(
  String id,
  AccountType type,
  AccountSubtype subtype,
  String profileKey,
) {
  return Account(
    id: id,
    name: id,
    type: type,
    subtype: subtype,
    profileKey: profileKey,
    balance: Money.zero(Currency.cny),
  );
}

Account _category(String id, AccountType type, String name) {
  return Account(
    id: id,
    name: name,
    type: type,
    balance: Money.zero(Currency.cny),
  );
}

Money _money(int minorUnits) =>
    Money(minorUnits: minorUnits, currency: Currency.cny);
