import 'package:smartflow/core/money/currency.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/credit/credit_command_api.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:smartflow/domain/credit/valobj/installment_stage_rule.dart';
import 'package:smartflow/feature/credit/provider/installment_query_providers.dart';
import 'package:smartflow/feature/credit/view_model/installment_contract_edit_state.dart';
import 'package:smartflow/feature/credit/view_model/installment_contract_edit_view_model.dart';
import 'package:smartflow/feature/credit/view_model/installment_terms_draft.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';

void main() {
  group('InstallmentContractEditViewModel', () {
    test(
      'metrics exceptions allow editing but programming errors propagate',
      () async {
        final service = _FakeInstallmentContractAppService(
          contract: _contract(),
          schedules: [_schedule(1)],
        );
        final recoverable = _container(
          service,
          metricsError: Exception('metrics unavailable'),
        );
        expect(
          (await _readState(recoverable) as InstallmentContractEditLoaded)
              .metrics,
          isNull,
        );
        final error = StateError('invalid metrics state');
        final broken = _container(service, metricsError: error);
        await expectLater(_readState(broken), throwsA(same(error)));
      },
    );

    test('loads contract and schedules into draft state', () async {
      final service = _FakeInstallmentContractAppService(
        contract: _contract(),
        schedules: [_schedule(1), _schedule(2)],
      );
      final container = _container(service);

      final state = await _readState(container);

      final loaded = state as InstallmentContractEditLoaded;
      expect(loaded.installment.id, 'contract-1');
      expect(loaded.stageDraft.stages, hasLength(1));
      expect(loaded.draft.map((row) => row.periodNo), [1, 2]);
      expect(
        loaded.stageDraft.stages.single.ratePeriod,
        InterestRatePeriod.monthly,
      );
    });

    test(
      'uses application preview to recalculate pending rows for submit',
      () async {
        final service = _FakeInstallmentContractAppService(
          contract: _contract(),
          schedules: [_schedule(1), _schedule(2)],
          previewResults: [
            RecalculatedSchedulePreview(
              scheduleId: 'schedule-1',
              periodNo: 1,
              expectedRepaymentDate: DateTime(2026, 2, 1),
              expectedPrincipal: const Money(
                minorUnits: 4000,
                currency: Currency.cny,
              ),
              expectedInterest: const Money(
                minorUnits: 120,
                currency: Currency.cny,
              ),
              expectedFee: const Money(minorUnits: 10, currency: Currency.cny),
            ),
            RecalculatedSchedulePreview(
              scheduleId: 'schedule-2',
              periodNo: 2,
              expectedRepaymentDate: DateTime(2026, 3, 1),
              expectedPrincipal: const Money(
                minorUnits: 6000,
                currency: Currency.cny,
              ),
              expectedInterest: const Money(
                minorUnits: 80,
                currency: Currency.cny,
              ),
              expectedFee: const Money(minorUnits: 20, currency: Currency.cny),
            ),
          ],
        );
        final container = _container(service);
        final viewModel = container.read(
          installmentContractEditViewModelProvider('contract-1').notifier,
        );
        await _readState(container);
        viewModel.setStageDraft(
          _draft(
            periods: '3',
            rate: '12',
            fee: '0.30',
            firstDate: DateTime(2026, 3, 1),
            lastDate: DateTime(2026, 5, 1),
          ),
        );

        final outcome = await viewModel.recalculate();

        expect(outcome, isA<UiActionSuccess<void>>());
        expect(service.planService.previewCommands, hasLength(1));
        final previewCommand = service.planService.previewCommands.single;
        expect(previewCommand.stageTerms!.totalPeriods, 3);
        expect(previewCommand.stageTerms!.firstDate, DateTime(2026, 3, 1));
        expect(previewCommand.stageTerms!.lastDate, DateTime(2026, 5, 1));
        expect(previewCommand.stageTerms!.repayments.single.rate!.ppm, 120000);
        expect(previewCommand.stageTerms!.totalFeeMinor, 30);
        final loaded =
            container
                    .read(
                      installmentContractEditViewModelProvider('contract-1'),
                    )
                    .value!
                as InstallmentContractEditLoaded;
        expect(loaded.draft.length, 2);
        expect(loaded.draft.map((row) => row.principal.minorUnits), [
          4000,
          6000,
        ]);
        expect(loaded.draft.map((row) => row.interest.minorUnits), [120, 80]);
        expect(loaded.draft.map((row) => row.fee.minorUnits), [10, 20]);
        expect(loaded.stagePlanPreviewed, isTrue);
        expect(loaded.planPreviewToken, 'preview-token');
        expect(loaded.manualPatchedPeriodNos, isEmpty);
        viewModel.setStageDraft(loaded.stageDraft);
        expect(
          (container
                      .read(
                        installmentContractEditViewModelProvider('contract-1'),
                      )
                      .requireValue
                  as InstallmentContractEditLoaded)
              .stagePlanPreviewed,
          isTrue,
        );
        viewModel.setStageDraft(_draft(periods: '4'));
        final changed =
            container
                    .read(
                      installmentContractEditViewModelProvider('contract-1'),
                    )
                    .requireValue
                as InstallmentContractEditLoaded;
        expect(changed.stagePlanPreviewed, isFalse);
        expect(changed.planPreviewToken, isNull);
        viewModel.setStageDraft(loaded.stageDraft);
        await viewModel.recalculate();
        await viewModel.submit();
        expect(service.updateCommands.last.planPreviewToken, 'preview-token');
      },
    );

    test('edits draft row amount and date', () async {
      final service = _FakeInstallmentContractAppService(
        contract: _contract(),
        schedules: [_schedule(1)],
      );
      final container = _container(service);
      final viewModel = container.read(
        installmentContractEditViewModelProvider('contract-1').notifier,
      );
      await _readState(container);

      viewModel
        ..applyAmount(
          _scheduleRow(container, 1),
          InstallmentAmountField.principal,
          const Money(minorUnits: 6000, currency: Currency.cny),
        )
        ..editScheduleDate(_scheduleRow(container, 1), DateTime(2026, 2, 2));

      final row = _scheduleRow(container, 1);
      expect(
        row.principal,
        const Money(minorUnits: 6000, currency: Currency.cny),
      );
      expect(row.date, DateTime(2026, 2, 2));
      final loaded =
          container
                  .read(installmentContractEditViewModelProvider('contract-1'))
                  .value!
              as InstallmentContractEditLoaded;
      expect(loaded.manualPatchedPeriodNos, {1});
    });

    test('submits update command and returns success', () async {
      final service = _FakeInstallmentContractAppService(
        contract: _contract(),
        schedules: [_schedule(1), _schedule(2)],
      );
      final container = _container(service);
      final viewModel = container.read(
        installmentContractEditViewModelProvider('contract-1').notifier,
      );
      await _readState(container);
      viewModel.setStageDraft(_draft(rate: '7.2', fixed: '55'));
      viewModel.applyAmount(
        _scheduleRow(container, 2),
        InstallmentAmountField.interest,
        const Money(minorUnits: 88, currency: Currency.cny),
      );

      final outcome = await viewModel.submit();

      expect(outcome, isA<SubmitSuccess>());
      final command = service.updateCommands.single;
      expect(command.contractId, 'contract-1');
      expect(command.stageTerms!.totalPeriods, 2);
      expect(
        command.stageTerms!.repayments.single.method,
        InstallmentRepaymentMethod.equalInstallment,
      );
      expect(command.stageTerms!.repayments.single.rate!.ppm, 72000);
      expect(
        (command.stageTerms!.repayments.single.installmentAmount
                as FixedInstallmentAmount)
            .amount
            .minorUnits,
        5500,
      );
      expect(command.schedulePatches.single.periodNo, 2);
      expect(
        command.schedulePatches.single.expectedInterest,
        const Money(minorUnits: 88, currency: Currency.cny),
      );
      final loaded =
          container
                  .read(installmentContractEditViewModelProvider('contract-1'))
                  .value!
              as InstallmentContractEditLoaded;
      expect(loaded.submitting, false);
    });

    test('maps business exception to submit failure', () async {
      final service = _FakeInstallmentContractAppService(
        contract: _contract(),
        schedules: [_schedule(1)],
        updateException: BusinessException(
          CreditErrorCode.contractPersistenceConflict,
          message: '合同数据已变化，请刷新后重试。',
        ),
      );
      final container = _container(service);
      final viewModel = container.read(
        installmentContractEditViewModelProvider('contract-1').notifier,
      );
      await _readState(container);

      final outcome = await viewModel.submit();

      expect(outcome, isA<SubmitFailure>());
      final failure = outcome as SubmitFailure;
      expect(
        failure.error.code,
        CreditErrorCode.contractPersistenceConflict.code,
      );
      expect(failure.error.message, '合同数据已变化，请刷新后重试。');
    });

    test('maps regular exception to unknown submit failure', () async {
      final service = _FakeInstallmentContractAppService(
        contract: _contract(),
        schedules: [_schedule(1)],
        updateException: Exception('database failed'),
      );
      final container = _container(service);
      final viewModel = container.read(
        installmentContractEditViewModelProvider('contract-1').notifier,
      );
      await _readState(container);

      final outcome = await viewModel.submit();

      expect(outcome, isA<SubmitFailure>());
      final failure = outcome as SubmitFailure;
      expect(failure.error.code, 'unknown');
      expect(failure.error.message, '未知错误，请稍后重试。');
      final loaded =
          container
                  .read(installmentContractEditViewModelProvider('contract-1'))
                  .value!
              as InstallmentContractEditLoaded;
      expect(loaded.submitting, false);
    });

    test('rethrows unexpected exception after resetting submitting', () async {
      final unexpected = StateError('unexpected');
      final service = _FakeInstallmentContractAppService(
        contract: _contract(),
        schedules: [_schedule(1)],
        updateException: unexpected,
      );
      final container = _container(service);
      final viewModel = container.read(
        installmentContractEditViewModelProvider('contract-1').notifier,
      );
      await _readState(container);

      await expectLater(() => viewModel.submit(), throwsA(same(unexpected)));
      final loaded =
          container
                  .read(installmentContractEditViewModelProvider('contract-1'))
                  .value!
              as InstallmentContractEditLoaded;
      expect(loaded.submitting, false);
    });
  });
}

ProviderContainer _container(
  _FakeInstallmentContractAppService service, {
  Object? metricsError,
}) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      installmentMetricsProvider.overrideWith((ref, id) async {
        if (metricsError != null) throw metricsError;
        return const ContractMetrics(
          monthlyIrr: null,
          nominalApr: null,
          xirr: null,
          totalRepayment: Money(minorUnits: 10100, currency: Currency.cny),
          totalInterest: Money(minorUnits: 100, currency: Currency.cny),
          totalFee: Money(minorUnits: 0, currency: Currency.cny),
          converged: false,
          unavailableReason: ContractMetricsUnavailableReason.noRateSolution,
        );
      }),
      installmentProvider.overrideWith(
        (ref, contractId) async => service.contract,
      ),
      installmentDetailProvider.overrideWith((ref, contractId) async {
        final contract = service.contract;
        return contract == null
            ? null
            : InstallmentDetailDTO(
                installment: contract,
                schedules: service.schedules,
              );
      }),
      installmentContractAppServiceProvider.overrideWithValue(service),
      installmentContractEditAppServiceProvider.overrideWithValue(service),
      installmentPlanAppServiceProvider.overrideWithValue(service.planService),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<InstallmentContractEditState> _readState(ProviderContainer container) {
  final subscription = container.listen(
    installmentContractEditViewModelProvider('contract-1'),
    (_, _) {},
  );
  addTearDown(subscription.close);
  return container.read(
    installmentContractEditViewModelProvider('contract-1').future,
  );
}

InstallmentContractDraftRow _scheduleRow(
  ProviderContainer container,
  int periodNo,
) {
  final loaded =
      container
              .read(installmentContractEditViewModelProvider('contract-1'))
              .value!
          as InstallmentContractEditLoaded;
  return loaded.draft.singleWhere((row) => row.periodNo == periodNo);
}

InstallmentDTO _contract() {
  return InstallmentDTO(
    id: 'contract-1',
    name: '家庭贷款',
    liabilityAccountId: 'loan',
    installmentType: InstallmentType.disbursement,
    disbursementAccountId: 'bank',
    sourceRefId: 'tx-disbursement',
    principal: const Money(minorUnits: 10000, currency: Currency.cny),
    borrowingDate: DateTime(2026, 1, 1),
    status: InstallmentContractStatus.active,
    createdAt: DateTime(2026, 1, 1),
    repaymentProgress: const InstallmentRepaymentProgressDTO(
      completedPeriodCount: 0,
      totalPeriodCount: 2,
      remainingPrincipal: Money(minorUnits: 10000, currency: Currency.cny),
      repaid: RepaymentAmountBreakdown(
        principal: Money(minorUnits: 0, currency: Currency.cny),
        interest: Money(minorUnits: 0, currency: Currency.cny),
        fee: Money(minorUnits: 0, currency: Currency.cny),
        discount: Money(minorUnits: 0, currency: Currency.cny),
      ),
    ),
    stageTerms: InstallmentContractTerms.singleStage(
      id: 'contract-1:stage:1',
      totalPeriods: 2,
      firstDate: DateTime(2026, 2, 1),
      lastDate: DateTime(2026, 3, 1),
      method: InstallmentRepaymentMethod.equalPrincipal,
      ratePeriod: InterestRatePeriod.monthly,
      ratePpm: 10000,
      accrual: InterestAccrualMethod.daily,
      feeMinor: 0,
      currency: Currency.cny,
    ),
  );
}

InstallmentScheduleDTO _schedule(
  int periodNo, {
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

class _FakeInstallmentContractAppService
    implements
        InstallmentContractAppService,
        InstallmentContractEditAppService {
  _FakeInstallmentContractAppService({
    required this.contract,
    required this.schedules,
    this.updateException,
    List<RecalculatedSchedulePreview> previewResults = const [],
  }) {
    planService.previewResults = previewResults;
  }

  final InstallmentDTO? contract;
  final List<InstallmentScheduleDTO> schedules;
  final Object? updateException;
  final planService = _FakeInstallmentPlanAppService();
  final updateCommands = <UpdateContractCommand>[];

  @override
  Future<void> updateContract(UpdateContractCommand command) async {
    updateCommands.add(command);
    final exception = updateException;
    if (exception != null) throw exception;
  }

  @override
  Future<void> updateContractDetails(UpdateContractDetailsCommand command) =>
      throw UnimplementedError();

  @override
  Future<void> deleteContract(DeleteContractCommand command) {
    throw UnimplementedError();
  }
}

class _FakeInstallmentPlanAppService implements InstallmentPlanAppService {
  List<RecalculatedSchedulePreview> previewResults = const [];
  final previewCommands = <PreviewContractRecalculationCommand>[];

  @override
  Future<ContractRecalculationPreview> previewContractRecalculation(
    PreviewContractRecalculationCommand command,
  ) async {
    previewCommands.add(command);
    return ContractRecalculationPreview(
      schedules: previewResults,
      token: 'preview-token',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

InstallmentTermsDraft _draft({
  String periods = '2',
  String rate = '',
  String fee = '',
  String fixed = '',
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  final current = InstallmentTermsDraft.contract(_contract().stageTerms);
  var stage = current.stages.single.copyWith(
    firstDate: firstDate,
    lastDate: lastDate,
    method: InstallmentRepaymentMethod.equalInstallment,
  );
  stage = stage
      .setInput(StageInput.periods, periods)
      .setInput(StageInput.rate, rate)
      .setInput(StageInput.fee, fee)
      .setInput(StageInput.fixedAmount, fixed);
  if (fixed.isNotEmpty) {
    stage = stage.copyWith(algorithm: InstallmentAmountAlgorithm.fixed);
  }
  return current.replace(stage);
}
