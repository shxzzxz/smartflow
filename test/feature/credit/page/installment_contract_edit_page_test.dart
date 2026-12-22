import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/feature/credit/widget/installment_schedule_editor.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/credit/credit_command_api.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:smartflow/feature/credit/page/installment_contract_edit_page.dart';
import 'package:smartflow/feature/credit/page/loan_configuration_page.dart';
import 'package:smartflow/feature/credit/widget/installment_terms_editor.dart';
import 'package:smartflow/feature/credit/provider/installment_query_providers.dart';

void main() {
  testWidgets(
    'configuration returns without recalculating and save commits the active cell',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(700, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final service = _FailingInstallmentContractAppService();
      final container = ProviderContainer(
        overrides: [
          installmentProvider.overrideWith(
            (ref, contractId) async => _contract(floating: true),
          ),
          installmentDetailProvider.overrideWith(
            (ref, contractId) async => InstallmentDetailDTO(
              installment: _contract(floating: true),
              schedules: [_schedule()],
            ),
          ),
          installmentMetricsProvider.overrideWith(
            (ref, contractId) async => _metrics,
          ),
          installmentContractAppServiceProvider.overrideWithValue(service),
          installmentContractEditAppServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: InstallmentContractEditPage(contractId: 'contract-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(InstallmentTermsEditor), findsNothing);
      expect(
        tester.getTopLeft(find.text('家庭贷款').first).dy,
        lessThan(tester.getTopLeft(find.text('分期基本信息')).dy),
      );
      expect(
        tester.getTopLeft(find.text('分期基本信息')).dy,
        lessThan(tester.getTopLeft(find.text('还款计划')).dy),
      );
      await tester.enterText(find.byType(TextField).first, '家庭贷款');
      await tester.tap(find.text('分期配置'));
      await tester.pumpAndSettle();
      expect(find.byType(LoanConfigurationPage), findsOneWidget);
      expect(find.text('产品模板'), findsNothing);
      expect(find.text('高级配置'), findsOneWidget);
      expect(find.text('利率类型'), findsNothing);
      expect(find.text('初始利率'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('contract-1:stage:1:rate')),
          matching: find.byType(SfTextField),
        ),
        '2',
      );
      await tester.ensureVisible(find.text('使用此配置'));
      await tester.tap(find.text('使用此配置'));
      await tester.pumpAndSettle();
      expect(find.byType(LoanConfigurationPage), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('i-1')),
          matching: find.text('0.50'),
        ),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('p-1')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('p-1')));
      await tester.pump();
      final editor = find.descendant(
        of: find.byKey(const ValueKey('p-1')),
        matching: find.byType(SfTextField),
      );
      await tester.enterText(editor, '60');

      await tester.ensureVisible(find.widgetWithText(FilledButton, '保存'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '保存'));
      await tester.pump();

      final patch = service.updateCommands.single.schedulePatches.single;
      expect(patch.periodNo, 1);
      expect(
        patch.expectedPrincipal,
        const Money(minorUnits: 6000, currency: Currency.cny),
      );
      expect(service.updateCommands.single.name, '家庭贷款');
      expect(service.updateCommands.single.regeneratePlan, isFalse);
      expect(
        service
            .updateCommands
            .single
            .stageTerms!
            .repayments
            .single
            .floatingRate,
        isNull,
      );
      expect(
        service.updateCommands.single.stageTerms!.repayments.single.rate!.ppm,
        20000,
      );
    },
  );

  testWidgets(
    'all schedule states allow amount editing without a status column',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final container = ProviderContainer(
        overrides: [
          installmentProvider.overrideWith((ref, id) async => _contract()),
          installmentDetailProvider.overrideWith(
            (ref, id) async => InstallmentDetailDTO(
              installment: _contract(),
              schedules: [
                _schedule(),
                _schedule(
                  periodNo: 2,
                  status: InstallmentScheduleStatus.partiallyPaid,
                ),
                _schedule(periodNo: 3, status: InstallmentScheduleStatus.paid),
                _schedule(
                  periodNo: 4,
                  status: InstallmentScheduleStatus.skipped,
                ),
              ],
            ),
          ),
          installmentMetricsProvider.overrideWith((ref, id) async => _metrics),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: InstallmentContractEditPage(contractId: 'contract-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('状态'), findsNothing);
      for (final period in [2, 3, 4]) {
        final cell = find.byKey(ValueKey('p-$period'));
        await tester.ensureVisible(cell);
        await tester.tap(cell);
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: cell, matching: find.byType(SfTextField)),
          findsOneWidget,
        );
      }
      await tester.tap(find.byKey(const ValueKey('p-1')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(InstallmentScheduleEditor),
          matching: find.byType(SfTextField),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

const _metrics = ContractMetrics(
  monthlyIrr: null,
  nominalApr: null,
  xirr: null,
  totalRepayment: Money(minorUnits: 10050, currency: Currency.cny),
  totalInterest: Money(minorUnits: 50, currency: Currency.cny),
  totalFee: Money(minorUnits: 0, currency: Currency.cny),
  converged: false,
  unavailableReason: ContractMetricsUnavailableReason.noRateSolution,
);

InstallmentDTO _contract({bool floating = false}) {
  return InstallmentDTO(
    id: 'contract-1',
    name: '家庭贷款',
    liabilityAccountId: 'loan',
    installmentType: InstallmentType.disbursement,
    disbursementAccountId: 'bank',
    sourceRefId: 'tx-disbursement',
    principal: const Money(minorUnits: 5000, currency: Currency.cny),
    borrowingDate: DateTime(2026, 1, 1),
    status: InstallmentContractStatus.active,
    createdAt: DateTime(2026, 1, 1),
    repaymentProgress: const InstallmentRepaymentProgressDTO(
      completedPeriodCount: 0,
      totalPeriodCount: 1,
      remainingPrincipal: Money(minorUnits: 5000, currency: Currency.cny),
      repaid: RepaymentAmountBreakdown(
        principal: Money(minorUnits: 0, currency: Currency.cny),
        interest: Money(minorUnits: 0, currency: Currency.cny),
        fee: Money(minorUnits: 0, currency: Currency.cny),
        discount: Money(minorUnits: 0, currency: Currency.cny),
      ),
    ),
    stageTerms: InstallmentContractTerms.singleStage(
      id: 'contract-1:stage:1',
      totalPeriods: 1,
      firstDate: DateTime(2026, 2, 1),
      lastDate: DateTime(2026, 2, 1),
      method: InstallmentRepaymentMethod.equalPrincipal,
      ratePeriod: floating
          ? InterestRatePeriod.annual
          : InterestRatePeriod.monthly,
      ratePpm: 10000,
      accrual: InterestAccrualMethod.daily,
      feeMinor: 0,
      currency: Currency.cny,
    ),
  );
}

InstallmentScheduleDTO _schedule({
  int periodNo = 1,
  InstallmentScheduleStatus status = InstallmentScheduleStatus.pending,
}) {
  return InstallmentScheduleDTO(
    id: 'schedule-$periodNo',
    contractId: 'contract-1',
    periodNo: periodNo,
    expectedRepaymentDate: DateTime(2026, periodNo + 1, 1),
    expectedPrincipal: const Money(minorUnits: 5000, currency: Currency.cny),
    expectedInterest: const Money(minorUnits: 50, currency: Currency.cny),
    expectedFee: Money.zero(Currency.cny),
    status: status,
    createdAt: DateTime(2026, 1, 1),
  );
}

class _FailingInstallmentContractAppService
    implements
        InstallmentContractAppService,
        InstallmentContractEditAppService {
  final updateCommands = <UpdateContractCommand>[];

  @override
  Future<void> updateContract(UpdateContractCommand command) async {
    updateCommands.add(command);
    throw Exception('stop after capturing the update');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
