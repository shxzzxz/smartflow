import '../../../helper/booking_context_fixtures.dart';
import '../../../helper/ledger_configuration_override.dart';
import '../../../helper/book_selection_override.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/credit/credit_command_api.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/orchestration/orchestration_command_api.dart';
import 'package:smartflow/application/shared/financial_data/exchange_rate_app_service.dart';
import 'package:smartflow/domain/shared/financial_data/data_provider.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_error_code.dart';
import 'package:smartflow/domain/orchestration/port/advance_case_repository.dart';
import 'package:smartflow/feature/amortization/provider/amortization_providers.dart';
import 'package:smartflow/feature/amortization/presentation/amortization_configuration_draft.dart';
import 'package:smartflow/feature/shared/provider/ledger_query_providers.dart';
import 'package:smartflow/feature/shared/provider/counterparty_providers.dart';
import 'package:smartflow/feature/shared/provider/tag_providers.dart';
import 'package:smartflow/feature/shared/provider/booking_quote_provider.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';
import 'package:smartflow/feature/transaction/presentation/transaction_form_presentation.dart';
import 'package:smartflow/feature/transaction/presentation/transaction_form_prefill.dart';
import 'package:smartflow/feature/transaction/view_model/transaction_form/transaction_account_options.dart';
import 'package:smartflow/feature/transaction/view_model/transaction_form/transaction_form_view_model.dart';
import 'package:smartflow/shared/account_profile/account_selection_policy.dart';
import 'package:smartflow/shared/account_profile/account_selection_purpose.dart';
import 'package:smartflow/shared/account_profile/account_profile_kind.dart';
import '../../../helper/advance_ownership_fixtures.dart';
import '../../../helper/fake_advance_case_repository.dart';

void main() {
  group('TransactionFormViewModel', () {
    for (final (mode, hasAmount) in [
      for (final mode in [
        TransactionFormMode.expense,
        TransactionFormMode.income,
        TransactionFormMode.transfer,
      ])
        for (final hasAmount in [true, false]) (mode, hasAmount),
    ]) {
      test(
        'screenshot $mode keeps CNY account options and rejects a USD selection hasAmount=$hasAmount',
        () async {
          final service = _FakeAdvanceOrchestrationAppService();
          final posting = _FakeTransactionPostingAppService();
          final container = _container(
            advanceOrchestrationService: service,
            postingService: posting,
            settlementAccounts: [
              _account('usd', currency: Currency.usd),
              _account('cash'),
              _account('bank'),
            ],
            expenseTree: [
              CategoryNode(
                account: _account('food', type: AccountType.expense),
              ),
            ],
            incomeTree: [
              CategoryNode(
                account: _account('salary', type: AccountType.income),
              ),
            ],
          );
          final prefill = TransactionFormPrefill(
            amount: hasAmount
                ? Money.parse('10', currency: Currency.cny)
                : null,
            occurredAt: DateTime(2026, 12, 7),
            note: '',
            reviewMessage: '',
            settlementAccountId: 'cash',
            fromAccountId: 'cash',
            toAccountId: 'bank',
            categoryId: mode == TransactionFormMode.income ? 'salary' : 'food',
          );
          final provider = transactionFormViewModelProvider(
            prefill: prefill,
            initialMode: mode,
          );
          final subscription = container.listen(provider, (_, _) {});
          addTearDown(subscription.close);
          final model = container.read(provider.notifier);
          expect(
            container
                .read(provider)
                .requireValue!
                .settlementAccounts
                .map((account) => account.id),
            ['cash', 'bank'],
          );
          if (mode == TransactionFormMode.expense) {
            model.setFromAccountId('usd');
          } else {
            model.setToAccountId('usd');
          }
          model.setBookingRate(Currency.usd, BookingRates.decodeRate('7'));
          expect(
            await model.submit(amountText: '10.00', noteText: ''),
            isA<SubmitFailure>(),
          );
          expect(service.createSceneCommands, isEmpty);
          expect(posting.incomeCommands, isEmpty);
          expect(posting.transferCommands, isEmpty);
          if (mode == TransactionFormMode.expense) {
            model.setFromAccountId('cash');
          } else {
            model.setToAccountId(
              mode == TransactionFormMode.transfer ? 'bank' : 'cash',
            );
          }
          container.invalidate(transactionAccountOptionsProvider);
          await container.pump();
          expect(
            container
                .read(provider)
                .requireValue!
                .settlementAccounts
                .map((account) => account.balance.currency),
            everyElement(Currency.cny),
          );
          expect(
            await model.submit(amountText: '10.00', noteText: ''),
            isA<SubmitSuccess>(),
          );
          final amount = switch (mode) {
            TransactionFormMode.expense =>
              service.createSceneCommands.single.amount,
            TransactionFormMode.income => posting.incomeCommands.single.amount,
            _ => posting.transferCommands.single.amount,
          };
          expect(amount, Money.parse('10', currency: Currency.cny));
        },
      );
    }

    test('screenshot allocated entry rejects foreign amounts', () async {
      final service = _FakeAdvanceOrchestrationAppService();
      final container = _container(
        advanceOrchestrationService: service,
        settlementAccounts: [_account('cash')],
        expenseTree: [
          CategoryNode(account: _account('food', type: AccountType.expense)),
        ],
      );
      final provider = transactionFormViewModelProvider(
        prefill: TransactionFormPrefill(
          amount: Money.parse('10', currency: Currency.cny),
          occurredAt: DateTime(2026, 12, 7),
          note: '',
          reviewMessage: '',
          settlementAccountId: 'cash',
          categoryId: 'food',
        ),
      );
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      final model = container.read(provider.notifier);
      model.useAllocatedEntry(Money.parse('10', currency: Currency.usd));
      model.setBookingRate(Currency.usd, BookingRates.decodeRate('7'));
      expect(
        await model.submit(amountText: '10', noteText: ''),
        isA<SubmitFailure>(),
      );
      expect(service.createSceneCommands, isEmpty);
    });

    test(
      'quote refresh preserves confirmation until the user adopts the reference',
      () async {
        final quotes = StreamController<ExchangeQuoteSnapshot>();
        addTearDown(quotes.close);
        final advance = _FakeAdvanceOrchestrationAppService();
        final container = _container(
          bookingQuotes: quotes.stream,
          settlementAccounts: [
            _account('usd', currency: Currency.usd),
            _account('cny'),
          ],
          advanceOrchestrationService: advance,
        );
        final subscription = container.listen(_provider(), (_, _) {});
        addTearDown(subscription.close);
        final model = container.read(_provider().notifier);
        model.setFromAccountId('usd');
        await model.setExpenseCategory(rootId: 'food', categoryId: 'food');
        await container.pump();
        void quote(int rate) => quotes.add((
          checkedAt: DateTime(2026),
          quotes: {
            Currency.usd: (
              currency: Currency.usd,
              date: DateTime(2026),
              source: DataProvider.safe,
              cnyPerUnit: BookingRates.decodeRate('$rate'),
            ),
          },
        ));
        quote(7);
        await container.pump();
        model.setBookingRate(Currency.usd, BookingRates.decodeRate('36/5'));
        quote(8);
        await container.pump();
        expect(
          await model.submit(amountText: '100', noteText: ''),
          isA<SubmitSuccess>(),
        );
        expect(
          advance.createSceneCommands.last.bookingRates.rateFor(Currency.usd),
          BookingRates.decodeRate('36/5'),
        );
        model.setBookingRate(Currency.usd, null);
        expect(
          await model.submit(amountText: '100', noteText: ''),
          isA<SubmitSuccess>(),
        );
        expect(
          advance.createSceneCommands.last.bookingRates.rateFor(Currency.usd),
          BookingRates.decodeRate('8'),
        );
        model.setFromAccountId('cny');
        expect(model.state.requireValue!.rateDraft.confirmed, isEmpty);
      },
    );
    for (final scene in [
      TransactionExpenseScene.amortization,
      TransactionExpenseScene.consumptionInstallment,
      TransactionExpenseScene.reimbursementAccount,
    ]) {
      test(
        'submits $scene in the account currency with a confirmed rate',
        () async {
          final installments = _FakeConsumptionInstallmentAppService();
          final amortization = _FakeAmortizationPlanAppService();
          final advance = _FakeAdvanceOrchestrationAppService();
          final cash = _account('cash', currency: Currency.usd);
          final container = _container(
            settlementAccounts: [cash],
            fundAccounts: [cash],
            liabilityAccounts: [
              _account(
                'credit',
                currency: Currency.usd,
                type: AccountType.liability,
                profileKey: AccountProfileKind.credit.key,
              ),
            ],
            advanceReceivableAccounts: [
              _account(
                'advance',
                currency: Currency.usd,
                profileKey: AccountProfileKind.reimbursement.key,
              ),
            ],
            prepaidExpenseAccounts: [
              _account(
                'prepaid',
                currency: Currency.usd,
                profileKey: AccountProfileKind.prepaidExpense.key,
              ),
            ],
            installmentService: installments,
            amortizationService: amortization,
            advanceOrchestrationService: advance,
          );
          final model = container.read(_provider().notifier);
          model.setExpenseScene(scene);
          await model.setExpenseCategory(rootId: 'food', categoryId: 'food');
          model.setAdvanceAccountId('advance');
          expect(model.state.requireValue!.originalCurrency, Currency.usd);
          model.setBookingRate(Currency.usd, BookingRates.decodeRate('7'));
          final outcome = await model.submit(
            amountText: '10.25',
            noteText: '',
            consumptionInstallment: ConsumptionInstallmentConfiguration(
              borrowingDate: DateTime(2026, 1, 1),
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
          expect(outcome, isA<SubmitSuccess>());
          final (amount, rates) = switch (scene) {
            TransactionExpenseScene.amortization => (
              amortization.commands.single.total,
              amortization.commands.single.bookingRates,
            ),
            TransactionExpenseScene.consumptionInstallment => (
              installments.consumptionCommands.single.amount,
              installments.consumptionCommands.single.bookingRates,
            ),
            _ => (
              advance.createSceneCommands.single.amount,
              advance.createSceneCommands.single.bookingRates,
            ),
          };
          expect(amount, Money.parse('10.25', currency: Currency.usd));
          expect(rates.rateFor(Currency.usd), BookingRates.decodeRate('7'));
        },
      );
    }

    for (final scene in [
      TransactionRelationScene.borrowing,
      TransactionRelationScene.lending,
    ]) {
      test(
        'submits $scene with original amount and its booking rate',
        () async {
          final posting = _FakeTransactionPostingAppService();
          final container = _container(
            postingService: posting,
            fundAccounts: [_account('cash', currency: Currency.usd)],
            ordinaryReceivableAccounts: [
              _account('receivable', currency: Currency.usd),
            ],
            liabilityAccounts: [
              _account(
                'debt',
                currency: Currency.usd,
                type: AccountType.liability,
              ),
            ],
          );
          final model = container.read(_provider().notifier);
          model
            ..setRelationScene(scene)
            ..setFromAccountId('cash')
            ..setToAccountId('cash')
            ..setLiabilityAccountId('debt')
            ..setOrdinaryReceivableAccountId('receivable')
            ..setBookingRate(Currency.usd, BookingRates.decodeRate('7'));
          expect(
            await model.submit(amountText: '12', noteText: ''),
            isA<SubmitSuccess>(),
          );
          final (amount, rates) = scene == TransactionRelationScene.borrowing
              ? (
                  posting.borrowingCommands.single.amount,
                  posting.borrowingCommands.single.bookingRates,
                )
              : (
                  posting.lendingCommands.single.amount,
                  posting.lendingCommands.single.bookingRates,
                );
          expect(amount, Money.parse('12', currency: Currency.usd));
          expect(rates.rateFor(Currency.usd), BookingRates.decodeRate('7'));
        },
      );
    }

    test(
      'missing screenshot amount stays empty until the user completes it',
      () async {
        final service = _FakeAdvanceOrchestrationAppService();
        final container = _container(
          advanceOrchestrationService: service,
          settlementAccounts: [_account('cash')],
          expenseTree: [
            CategoryNode(account: _account('books', type: AccountType.expense)),
          ],
        );
        final prefill = TransactionFormPrefill(
          occurredAt: DateTime(2026, 3, 4),
          note: '示例图书',
          reviewMessage: '',
          settlementAccountId: 'cash',
          categoryId: 'books',
        );
        final provider = transactionFormViewModelProvider(prefill: prefill);
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);
        final state = container.read(provider).requireValue!;
        expect(state.initialValues.amount, isEmpty);
        expect(state.initialValues.note, '示例图书');
        expect(state.occurredAt, prefill.occurredAt);
        final model = container.read(provider.notifier);
        expect(
          await model.submit(amountText: '', noteText: '示例图书'),
          isA<SubmitFailure>(),
        );
        expect(service.createSceneCommands, isEmpty);
        expect(
          await model.submit(amountText: '28.50', noteText: '示例图书'),
          isA<SubmitSuccess>(),
        );
        expect(
          service.createSceneCommands.single.amount,
          Money.parse('28.50', currency: Currency.cny),
        );
      },
    );

    test(
      'requires an account when screenshot prefill has no usable default and saves corrected input',
      () async {
        final service = _FakeAdvanceOrchestrationAppService();
        final container = _container(
          advanceOrchestrationService: service,
          settlementAccounts: [_account('cash')],
          expenseTree: [
            CategoryNode(account: _account('books', type: AccountType.expense)),
          ],
        );
        final prefill = TransactionFormPrefill(
          amount: Money.parse('12.35', currency: Currency.cny),
          occurredAt: DateTime(2026, 3, 4),
          note: '示例图书',
          reviewMessage: '请核对',
          categoryId: 'books',
        );
        final provider = transactionFormViewModelProvider(prefill: prefill);
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);
        final viewModel = container.read(provider.notifier);
        expect(service.createSceneCommands, isEmpty);
        final rejected = await viewModel.submit(
          amountText: '12.35',
          noteText: '示例图书',
        );
        expect(rejected, isA<SubmitFailure>());
        expect(service.createSceneCommands, isEmpty);
        viewModel.setFromAccountId('cash');
        final result = await viewModel.submit(
          amountText: '14.00',
          noteText: '修正后的备注',
        );
        expect(result, isA<SubmitSuccess>());
        expect(
          service.createSceneCommands.single.amount,
          Money.parse('14.00', currency: Currency.cny),
        );
        expect(service.createSceneCommands.single.note, '修正后的备注');
        expect(
          service.createSceneCommands.single.occurredAt,
          DateTime(2026, 3, 4),
        );
      },
    );
    for (final missingFrom in [true, false]) {
      test(
        'screenshot transfer requires both existing accounts missingFrom=$missingFrom',
        () async {
          final posting = _FakeTransactionPostingAppService();
          final container = _container(
            postingService: posting,
            settlementAccounts: [_account('cash'), _account('bank')],
          );
          final prefill = TransactionFormPrefill(
            amount: Money.parse('465.75', currency: Currency.cny),
            occurredAt: DateTime(2026, 4, 5),
            note: '',
            reviewMessage: '',
            fromAccountId: missingFrom ? null : 'cash',
            toAccountId: missingFrom ? 'bank' : null,
          );
          final provider = transactionFormViewModelProvider(
            prefill: prefill,
            initialMode: TransactionFormMode.transfer,
          );
          final subscription = container.listen(provider, (_, _) {});
          addTearDown(subscription.close);
          final viewModel = container.read(provider.notifier);
          expect(
            await viewModel.submit(amountText: '465.75', noteText: ''),
            isA<SubmitFailure>(),
          );
          expect(posting.transferCommands, isEmpty);
          viewModel
            ..setFromAccountId('cash')
            ..setToAccountId('bank');
          expect(
            await viewModel.submit(amountText: '465.75', noteText: ''),
            isA<SubmitSuccess>(),
          );
          final command = posting.transferCommands.single;
          expect(command.outgoingAllocations.single.accountId, 'cash');
          expect(command.incomingAllocations.single.accountId, 'bank');
        },
      );
    }

    test(
      'applies recognized initial values once and preserves subsequent selections',
      () {
        final container = _container(
          settlementAccounts: [_account('cash')],
          expenseTree: [
            CategoryNode(account: _account('books', type: AccountType.expense)),
          ],
        );
        final prefill = TransactionFormPrefill(
          amount: Money.parse('12.35', currency: Currency.cny),
          occurredAt: DateTime(2026, 3, 4, 12, 5),
          note: '示例图书',
          reviewMessage: '请核对',
          settlementAccountId: 'cash',
          categoryId: 'books',
        );
        final provider = transactionFormViewModelProvider(prefill: prefill);
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);
        final initial = container.read(provider).requireValue!;
        expect(initial.initialValues.amount, '12.35');
        expect(initial.initialValues.note, '示例图书');
        expect(initial.occurredAt, DateTime(2026, 3, 4, 12, 5));
        expect(initial.fromAccountId, 'cash');
        expect(initial.expenseCategoryId, 'books');
        container.read(provider.notifier).setOccurredAt(DateTime(2026, 3, 5));
        expect(
          container.read(provider).requireValue!.occurredAt,
          DateTime(2026, 3, 5),
        );
      },
    );
    test(
      'choosing a category keeps a screenshot account empty until manually selected',
      () async {
        final history = _FakeTransactionQueryService({
          'books': 'bank',
          'other': 'cash',
        });
        final container = _container(
          transactionQueryService: history,
          settlementAccounts: [_account('cash'), _account('bank')],
          expenseTree: [
            CategoryNode(account: _account('books', type: AccountType.expense)),
            CategoryNode(account: _account('other', type: AccountType.expense)),
          ],
        );
        final prefill = TransactionFormPrefill(
          amount: Money.parse('12.35', currency: Currency.cny),
          occurredAt: DateTime(2026, 3, 4),
          note: '',
          reviewMessage: '',
        );
        final provider = transactionFormViewModelProvider(prefill: prefill);
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);
        final model = container.read(provider.notifier);
        expect(container.read(provider).requireValue!.fromAccountId, isNull);
        await model.setExpenseCategory(rootId: 'books', categoryId: 'books');
        expect(container.read(provider).requireValue!.fromAccountId, isNull);
        model.setFromAccountId('bank');
        await model.setExpenseCategory(rootId: 'other', categoryId: 'other');
        expect(container.read(provider).requireValue!.fromAccountId, 'bank');
      },
    );

    test(
      'initializes an amortization transaction with its requested scene',
      () {
        final container = _container(
          fundAccounts: [_account('cash')],
          prepaidExpenseAccounts: [
            _account(
              'prepaid',
              profileKey: AccountProfileKind.prepaidExpense.key,
            ),
          ],
          deferredIncomeAccounts: [
            _account(
              'deferred',
              profileKey: AccountProfileKind.deferredIncome.key,
            ),
          ],
        );

        final prepaid = container
            .read(
              transactionFormViewModelProvider(
                initialMode: TransactionFormMode.expense,
                initialAmortizationKind: AmortizationKind.prepaidExpense,
                initialAmortizationDeferralAccountId: 'prepaid',
              ),
            )
            .requireValue!;
        expect(prepaid.expenseScene, TransactionExpenseScene.amortization);
        expect(prepaid.incomeScene, TransactionIncomeScene.ordinary);
        expect(prepaid.fromAccountId, 'cash');
        expect(prepaid.amortizationDeferralAccountId, 'prepaid');
        expect(prepaid.initialValues.amortizationConfiguration, isNull);

        final deferred = container
            .read(
              transactionFormViewModelProvider(
                initialMode: TransactionFormMode.income,
                initialAmortizationKind: AmortizationKind.deferredIncome,
                initialAmortizationDeferralAccountId: 'deferred',
              ),
            )
            .requireValue!;
        expect(deferred.expenseScene, TransactionExpenseScene.ordinary);
        expect(deferred.incomeScene, TransactionIncomeScene.amortization);
        expect(deferred.toAccountId, 'cash');
        expect(deferred.amortizationDeferralAccountId, 'deferred');
      },
    );

    test(
      'defaults prepaid amortization to a credit settlement account without funds',
      () {
        final container = _container(
          settlementAccounts: [
            _account(
              'credit',
              type: AccountType.liability,
              profileKey: AccountProfileKind.credit.key,
            ),
          ],
          prepaidExpenseAccounts: [
            _account(
              'prepaid',
              profileKey: AccountProfileKind.prepaidExpense.key,
            ),
          ],
        );

        final state = container
            .read(
              transactionFormViewModelProvider(
                initialMode: TransactionFormMode.expense,
                initialAmortizationKind: AmortizationKind.prepaidExpense,
                initialAmortizationDeferralAccountId: 'prepaid',
              ),
            )
            .requireValue!;

        expect(state.fromAccountId, 'credit');
      },
    );

    test('initializes a borrowing form with its liability account', () {
      final container = _container(
        liabilityAccounts: [_account('payable', type: AccountType.liability)],
      );

      final state = container
          .read(
            transactionFormViewModelProvider(
              initialMode: TransactionFormMode.borrowing,
              initialLiabilityAccountId: 'payable',
            ),
          )
          .requireValue!;

      expect(state.liabilityAccountId, 'payable');
      expect(state.toAccountId, isNull);
    });

    test('maps edit loading, data, and not-found snapshots', () {
      final detail = _transactionDetail();
      final accounts = {
        'cash': _account('cash'),
        'food': _account('food', type: AccountType.expense),
      };
      final commonOverrides = [
        categoryTreeProvider(AccountType.expense).overrideWithValue(
          AsyncData([CategoryNode(account: accounts['food']!)]),
        ),
        categoryTreeProvider(
          AccountType.income,
        ).overrideWithValue(const AsyncData(<CategoryNode>[])),
        accountsByIdProvider.overrideWithValue(AsyncData(accounts)),
        counterpartyListProvider.overrideWithValue(
          const AsyncData(<CounterpartyView>[]),
        ),
        tagListProvider.overrideWithValue(const AsyncData(<TagView>[])),
        transactionTagIdsProvider(
          'tx-1',
        ).overrideWithValue(const AsyncData(<String>{})),
      ];

      final loading = ProviderContainer(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          ...commonOverrides,
          transactionDetailProvider(
            'tx-1',
          ).overrideWithValue(AsyncData(detail)),
          transactionAccountOptionsProvider.overrideWithValue(
            const AsyncLoading(),
          ),
        ],
      );
      addTearDown(loading.dispose);
      expect(
        loading.read(
          transactionFormViewModelProvider(editTransactionId: 'tx-1'),
        ),
        isA<AsyncLoading<TransactionFormState?>>(),
      );

      final loaded = ProviderContainer(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          ...commonOverrides,
          transactionDetailProvider(
            'tx-1',
          ).overrideWithValue(AsyncData(detail)),
          transactionAccountOptionsProvider.overrideWithValue(
            AsyncData(
              TransactionAccountOptions(
                settlementAccounts: [accounts['cash']!],
              ),
            ),
          ),
        ],
      );
      addTearDown(loaded.dispose);
      final loadedState = loaded
          .read(transactionFormViewModelProvider(editTransactionId: 'tx-1'))
          .requireValue!;
      expect(loadedState.initialValues.amount, '12.34');
      expect(loadedState.initialValues.note, 'note');
      expect(loadedState.mode, TransactionFormMode.expense);
      expect(loadedState.expenseCategoryId, 'food');
      expect(loadedState.fromAccountId, 'cash');

      final missing = ProviderContainer(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          ...commonOverrides,
          transactionAccountOptionsProvider.overrideWithValue(
            AsyncData(
              TransactionAccountOptions(
                settlementAccounts: [accounts['cash']!],
              ),
            ),
          ),
          transactionDetailProvider(
            'tx-1',
          ).overrideWithValue(const AsyncData(null)),
        ],
      );
      addTearDown(missing.dispose);
      expect(
        missing
            .read(transactionFormViewModelProvider(editTransactionId: 'tx-1'))
            .requireValue,
        isNull,
      );
    });

    test('rejects child transaction types in the generic edit form', () {
      final detail = TransactionReadModel.fromTransaction(
        transaction: Transaction(
          bookingRates: testBookingRates(),
          id: 'refund',
          parentTransactionId: 'parent',
          businessPurpose: BusinessPurpose.refund,
          occurredAt: DateTime(2026, 7, 23),
          primaryAmount: const Money(minorUnits: 1000, currency: Currency.cny),
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
          sourceKind: SourceKind.manual,
        ),
        createdAt: DateTime(2026, 7, 23),
        lines: const [],
      );
      final container = _container(
        editTransactionId: 'refund',
        editDetail: detail,
      );

      expect(
        container
            .read(transactionFormViewModelProvider(editTransactionId: 'refund'))
            .requireValue,
        isNull,
      );
    });

    test('loads multi-category and multi-account income in allocated mode', () {
      final detail = TransactionReadModel.fromTransaction(
        transaction: Transaction(
          bookingRates: testBookingRates(),
          id: 'income-1',
          businessPurpose: BusinessPurpose.dailyIncome,
          occurredAt: DateTime(2026, 1, 2),
          primaryAmount: const Money(minorUnits: 1000, currency: Currency.cny),
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
          sourceKind: SourceKind.manual,
        ),
        createdAt: DateTime(2026, 1, 2),
        lines: const [
          TransactionLine(
            id: 'salary',
            transactionId: 'income-1',
            lineNo: 1,
            role: TransactionRole.category,
            accountId: 'salary',
            amount: Money(minorUnits: 700, currency: Currency.cny),
          ),
          TransactionLine(
            id: 'bonus',
            transactionId: 'income-1',
            lineNo: 2,
            role: TransactionRole.category,
            accountId: 'bonus',
            amount: Money(minorUnits: 300, currency: Currency.cny),
          ),
          TransactionLine(
            id: 'bank',
            transactionId: 'income-1',
            lineNo: 3,
            role: TransactionRole.settlementIn,
            accountId: 'bank',
            amount: Money(minorUnits: 600, currency: Currency.cny),
          ),
          TransactionLine(
            id: 'cash',
            transactionId: 'income-1',
            lineNo: 4,
            role: TransactionRole.settlementIn,
            accountId: 'cash',
            amount: Money(minorUnits: 400, currency: Currency.cny),
          ),
        ],
      );
      final container = _container(
        editTransactionId: 'income-1',
        editDetail: detail,
        accountsById: {
          'salary': _account('salary', type: AccountType.income),
          'bonus': _account('bonus', type: AccountType.income),
          'bank': _account('bank'),
          'cash': _account('cash'),
        },
      );

      final state = container
          .read(transactionFormViewModelProvider(editTransactionId: 'income-1'))
          .requireValue!;

      expect(state.mode, TransactionFormMode.income);
      expect(state.entryMode, TransactionEntryMode.allocated);
      expect(state.categoryAllocations.map((item) => item.accountId), [
        'salary',
        'bonus',
      ]);
      expect(state.settlementAllocations.map((item) => item.accountId), [
        'bank',
        'cash',
      ]);
    });

    test('creates daily expense command and returns success', () async {
      final posting = _FakeTransactionPostingAppService();
      final orchestration = _FakeAdvanceOrchestrationAppService();
      final container = _container(
        postingService: posting,
        advanceOrchestrationService: orchestration,
        settlementAccounts: [_account('cash')],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setOccurredAt(DateTime(2026, 1, 2, 8, 30))
        ..setExpenseCategory(rootId: 'food', categoryId: 'lunch')
        ..setFromAccountId('cash')
        ..setExcludeStats(true)
        ..setExcludeBudget(true);

      final outcome = await viewModel.submit(
        amountText: '12.34',
        noteText: ' lunch ',
      );

      expect(
        outcome,
        isA<SubmitSuccess>(),
        reason: outcome is SubmitFailure ? outcome.error.message : null,
      );
      expect(container.read(_provider()).requireValue!.submitting, false);
      final command = orchestration.createSceneCommands.single;
      expect(command.target, isA<OrdinaryExpenseSceneTarget>());
      expect(
        command.amount,
        const Money(minorUnits: 1234, currency: Currency.cny),
      );
      expect(command.settlementAllocations.single.accountId, 'cash');
      expect(command.categoryAllocations.single.accountId, 'lunch');
      expect(command.occurredAt, DateTime(2026, 1, 2, 8, 30));
      expect(command.note, 'lunch');
      expect(command.isExcludedFromStats, true);
      expect(command.isExcludedFromBudget, true);
    });

    test(
      'creates consumption installment from complete split payment allocations',
      () async {
        final installmentService = _FakeConsumptionInstallmentAppService();
        final container = _container(
          settlementAccounts: [
            _account('cash'),
            _account(
              'credit',
              type: AccountType.liability,
              profileKey: AccountProfileKind.credit.key,
            ),
          ],
          fundAccounts: [_account('cash')],
          liabilityAccounts: [
            _account(
              'credit',
              type: AccountType.liability,
              profileKey: AccountProfileKind.credit.key,
            ),
          ],
          installmentService: installmentService,
        );
        final viewModel = container.read(_provider().notifier);
        final terms = InstallmentContractTerms.singleStage(
          id: 'stage-1',
          totalPeriods: 12,
          firstDate: DateTime(2026, 2, 1),
          lastDate: DateTime(2027, 1, 1),
          method: InstallmentRepaymentMethod.equalInstallment,
          accrual: InterestAccrualMethod.monthly,
          currency: Currency.cny,
        );

        viewModel
          ..setExpenseScene(TransactionExpenseScene.consumptionInstallment)
          ..setExpenseCategory(rootId: 'food', categoryId: 'food')
          ..useAllocatedEntry(
            const Money(minorUnits: 5000, currency: Currency.cny),
          )
          ..setSettlementAllocations(const [
            AccountAmountAllocation(
              accountId: 'cash',
              amount: Money(minorUnits: 1000, currency: Currency.cny),
            ),
            AccountAmountAllocation(
              accountId: 'credit',
              amount: Money(minorUnits: 4000, currency: Currency.cny),
            ),
          ])
          ..setExcludeStats(true)
          ..setExcludeBudget(true);

        final linkedTotal = viewModel.applyConsumptionInstallmentAmount(
          const Money(minorUnits: 4500, currency: Currency.cny),
        );
        expect(
          linkedTotal,
          const Money(minorUnits: 5500, currency: Currency.cny),
        );

        final outcome = await viewModel.submit(
          amountText: '55.00',
          noteText: '手机首付',
          consumptionInstallment: ConsumptionInstallmentConfiguration(
            borrowingDate: DateTime(2026, 1, 1),
            stageTerms: terms,
          ),
        );

        expect(outcome, isA<SubmitSuccess>());
        final command = installmentService.consumptionCommands.single;
        expect(command.liabilityAccountId, 'credit');
        expect(
          command.amount,
          const Money(minorUnits: 5500, currency: Currency.cny),
        );
        expect(command.categoryAllocations.single.accountId, 'food');
        expect(
          command.settlementAllocations.map(
            (allocation) => allocation.accountId,
          ),
          ['cash', 'credit'],
        );
        expect(
          command.settlementAllocations.map(
            (allocation) => allocation.amount.minorUnits,
          ),
          [1000, 4500],
        );
        expect(command.stageTerms, same(terms));
        expect(command.borrowingDate, DateTime(2026, 1, 1));
        expect(command.borrowingDate, isNot(command.occurredAt));
        expect(command.isExcludedFromStats, isTrue);
        expect(command.isExcludedFromBudget, isTrue);
      },
    );

    test('creates a prepaid expense amortization plan', () async {
      final amortizationService = _FakeAmortizationPlanAppService();
      final container = _container(
        amortizationService: amortizationService,
        settlementAccounts: [_account('cash')],
        fundAccounts: [_account('cash')],
        prepaidExpenseAccounts: [
          _account(
            'prepaid',
            profileKey: AccountProfileKind.prepaidExpense.key,
          ),
        ],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setExpenseScene(TransactionExpenseScene.amortization)
        ..setExpenseCategory(rootId: 'food', categoryId: 'lunch')
        ..setOccurredAt(DateTime(2026, 3, 15, 8, 30))
        ..setExcludeStats(true)
        ..setExcludeBudget(true);

      final state = container.read(_provider()).requireValue!;
      expect(state.amortizationKind, AmortizationKind.prepaidExpense);
      expect(state.amortizationDeferralAccountId, 'prepaid');

      final outcome = await viewModel.submit(
        amountText: '1200',
        noteText: '年费',
        amortizationConfiguration: AmortizationConfigurationDraft(
          firstRecognitionAt: DateTime(2026, 4, 15),
          cadenceUnit: AmortizationCadenceUnit.monthly,
          cadenceInterval: 1,
          recognitionCount: 12,
        ),
      );

      expect(outcome, isA<SubmitSuccess>());
      final command = amortizationService.commands.single;
      expect(command.kind, AmortizationKind.prepaidExpense);
      expect(
        command.total,
        const Money(minorUnits: 120000, currency: Currency.cny),
      );
      expect(command.fundingAllocations.single.accountId, 'cash');
      expect(command.deferralAccountId, 'prepaid');
      expect(command.recognitionAllocations.single.accountId, 'lunch');
      expect(command.firstRecognitionAt, DateTime(2026, 4, 15));
      expect(command.cadenceUnit, AmortizationCadenceUnit.monthly);
      expect(command.cadenceInterval, 1);
      expect(command.recognitionCount, 12);
      expect(command.occurredAt, DateTime(2026, 3, 15, 8, 30));
      expect(command.initialIsExcludedFromStats, isTrue);
      expect(command.initialIsExcludedFromBudget, isTrue);
      expect(command.initialNote, '年费');
    });

    test(
      'creates prepaid amortization from a selected credit settlement account',
      () async {
        final amortizationService = _FakeAmortizationPlanAppService();
        final container = _container(
          amortizationService: amortizationService,
          settlementAccounts: [
            _account('cash'),
            _account(
              'credit',
              type: AccountType.liability,
              profileKey: AccountProfileKind.credit.key,
            ),
          ],
          fundAccounts: [_account('cash')],
          prepaidExpenseAccounts: [
            _account(
              'prepaid',
              profileKey: AccountProfileKind.prepaidExpense.key,
            ),
          ],
        );
        final viewModel = container.read(_provider().notifier);

        viewModel
          ..setFromAccountId('credit')
          ..setExpenseScene(TransactionExpenseScene.amortization)
          ..setExpenseCategory(rootId: 'food', categoryId: 'lunch');

        final state = container.read(_provider()).requireValue!;
        expect(state.fromAccountId, 'credit');

        final outcome = await viewModel.submit(
          amountText: '1200',
          noteText: '',
          amortizationConfiguration: AmortizationConfigurationDraft(
            firstRecognitionAt: DateTime(2026, 4, 15),
            cadenceUnit: AmortizationCadenceUnit.monthly,
            cadenceInterval: 1,
            recognitionCount: 12,
          ),
        );

        expect(
          outcome,
          isA<SubmitSuccess>(),
          reason: outcome is SubmitFailure ? outcome.error.message : null,
        );
        expect(
          amortizationService
              .commands
              .single
              .fundingAllocations
              .single
              .accountId,
          'credit',
        );
      },
    );

    test('keeps a credit account when moving amortization to split entry', () {
      final container = _container(
        settlementAccounts: [
          _account('cash'),
          _account(
            'credit',
            type: AccountType.liability,
            profileKey: AccountProfileKind.credit.key,
          ),
        ],
        fundAccounts: [_account('cash')],
        prepaidExpenseAccounts: [
          _account(
            'prepaid',
            profileKey: AccountProfileKind.prepaidExpense.key,
          ),
        ],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setExpenseScene(TransactionExpenseScene.amortization)
        ..setExpenseCategory(rootId: 'food', categoryId: 'lunch')
        ..setFromAccountId('credit')
        ..useAllocatedEntry(
          const Money(minorUnits: 120000, currency: Currency.cny),
        );

      final state = container.read(_provider()).requireValue!;
      expect(state.settlementAllocations.single.accountId, 'credit');
    });

    test(
      'creates amortization with multiple categories and funding accounts',
      () async {
        final amortizationService = _FakeAmortizationPlanAppService();
        final container = _container(
          amortizationService: amortizationService,
          settlementAccounts: [_account('cash'), _account('bank')],
          fundAccounts: [_account('cash'), _account('bank')],
          prepaidExpenseAccounts: [
            _account(
              'prepaid',
              profileKey: AccountProfileKind.prepaidExpense.key,
            ),
          ],
        );
        final viewModel = container.read(_provider().notifier);

        viewModel
          ..setExpenseScene(TransactionExpenseScene.amortization)
          ..useAllocatedEntry(
            const Money(minorUnits: 120000, currency: Currency.cny),
          )
          ..setCategoryAllocations(const [
            AccountAmountAllocation(
              accountId: 'rent',
              amount: Money(minorUnits: 70000, currency: Currency.cny),
            ),
            AccountAmountAllocation(
              accountId: 'utilities',
              amount: Money(minorUnits: 50000, currency: Currency.cny),
            ),
          ])
          ..setSettlementAllocations(const [
            AccountAmountAllocation(
              accountId: 'cash',
              amount: Money(minorUnits: 30000, currency: Currency.cny),
            ),
            AccountAmountAllocation(
              accountId: 'bank',
              amount: Money(minorUnits: 90000, currency: Currency.cny),
            ),
          ]);

        final outcome = await viewModel.submit(
          amountText: '1200',
          noteText: '办公费用',
          amortizationConfiguration: AmortizationConfigurationDraft(
            firstRecognitionAt: DateTime(2026, 4, 15),
            cadenceUnit: AmortizationCadenceUnit.monthly,
            cadenceInterval: 1,
            recognitionCount: 12,
          ),
        );

        expect(
          outcome,
          isA<SubmitSuccess>(),
          reason: outcome is SubmitFailure ? outcome.error.message : null,
        );
        final command = amortizationService.commands.single;
        expect(
          command.recognitionAllocations.map(
            (allocation) =>
                (allocation.accountId, allocation.amount.minorUnits),
          ),
          [('rent', 70000), ('utilities', 50000)],
        );
        expect(
          command.fundingAllocations.map(
            (allocation) =>
                (allocation.accountId, allocation.amount.minorUnits),
          ),
          [('cash', 30000), ('bank', 90000)],
        );
      },
    );

    test('creates a deferred income amortization plan', () async {
      final amortizationService = _FakeAmortizationPlanAppService();
      final container = _container(
        amortizationService: amortizationService,
        settlementAccounts: [_account('cash')],
        fundAccounts: [_account('cash')],
        deferredIncomeAccounts: [
          _account(
            'deferred',
            type: AccountType.liability,
            profileKey: AccountProfileKind.deferredIncome.key,
          ),
        ],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setIncomeScene(TransactionIncomeScene.amortization)
        ..setIncomeCategory(rootId: 'salary', categoryId: 'salary')
        ..setExcludeStats(true);

      final state = container.read(_provider()).requireValue!;
      expect(state.amortizationKind, AmortizationKind.deferredIncome);
      expect(state.amortizationDeferralAccountId, 'deferred');
      expect(state.toAccountId, 'cash');

      final outcome = await viewModel.submit(
        amountText: '600',
        noteText: '服务费',
        amortizationConfiguration: AmortizationConfigurationDraft(
          firstRecognitionAt: DateTime(2026, 4, 1),
          cadenceUnit: AmortizationCadenceUnit.monthly,
          cadenceInterval: 1,
          recognitionCount: 6,
        ),
      );

      expect(outcome, isA<SubmitSuccess>());
      final command = amortizationService.commands.single;
      expect(command.kind, AmortizationKind.deferredIncome);
      expect(
        command.total,
        const Money(minorUnits: 60000, currency: Currency.cny),
      );
      expect(command.fundingAllocations.single.accountId, 'cash');
      expect(command.deferralAccountId, 'deferred');
      expect(command.recognitionAllocations.single.accountId, 'salary');
      expect(command.initialIsExcludedFromStats, isTrue);
    });

    for (final currency in [Currency.cny, Currency.usd]) {
      test(
        'loads and updates amortization through the transaction form: $currency',
        () async {
          final rates = BookingRates(Currency.cny, {
            if (currency != Currency.cny)
              currency: BookingRates.decodeRate('7'),
          });
          final amortizationService = _FakeAmortizationPlanAppService();
          final plan = AmortizationPlan.create(
            id: 'plan',
            kind: AmortizationKind.prepaidExpense,
            deferralAccountId: 'prepaid',
            fundingAllocations: [
              AccountAmountAllocation(
                accountId: 'cash',
                amount: Money(minorUnits: 30000, currency: currency),
              ),
            ],
            categoryAllocations: [
              AccountAmountAllocation(
                accountId: 'lunch',
                amount: Money(minorUnits: 30000, currency: currency),
              ),
            ],
            originalAmount: Money(minorUnits: 30000, currency: currency),
            cadenceUnit: AmortizationCadenceUnit.monthly,
            cadenceInterval: 1,
            firstRecognitionAt: DateTime(2026, 2, 1),
            recognitionCount: 3,
            initialTransactionId: 'initial',
          );
          final ownership = TransactionOwnership(
            ownerType: orchestrationAmortizationOwnerType,
            ownerId: plan.id,
          );
          final initialDetail = TransactionReadModel.fromTransaction(
            transaction: Transaction(
              id: 'initial',
              businessPurpose: BusinessPurpose.transfer,
              occurredAt: DateTime(2026, 1, 1),
              primaryAmount: plan.originalAmount,
              bookingRates: rates,
              baseAmount: rates.book(plan.originalAmount).baseAmount,
              note: '旧备注',
              ownership: ownership,
              sourceKind: SourceKind.manual,
              isExcludedFromStats: false,
              isExcludedFromBudget: false,
            ),
          );
          final periodDetail = TransactionReadModel.fromTransaction(
            transaction: Transaction(
              bookingRates: rates,
              id: 'period',
              businessPurpose: BusinessPurpose.dailyExpense,
              occurredAt: DateTime(2026, 2, 1),
              primaryAmount: Money(minorUnits: 10000, currency: currency),
              ownership: ownership,
              sourceKind: SourceKind.auto,
              isExcludedFromStats: false,
              isExcludedFromBudget: false,
            ),
          );
          final cash = _account(
            'cash',
            currency: currency,
            profileKey: AccountProfileKind.fund.key,
          );
          final prepaid = _account(
            'prepaid',
            currency: currency,
            profileKey: AccountProfileKind.prepaidExpense.key,
          );
          final lunch = _account('lunch', type: AccountType.expense);
          final container = _container(
            editTransactionId: 'period',
            editDetail: periodDetail,
            amortizationPlan: plan,
            amortizationInitialDetail: initialDetail,
            amortizationService: amortizationService,
            accountsById: {cash.id: cash, prepaid.id: prepaid, lunch.id: lunch},
            settlementAccounts: [cash],
            fundAccounts: [cash],
            prepaidExpenseAccounts: [prepaid],
            expenseTree: [
              CategoryNode(
                account: _account('food', type: AccountType.expense),
                children: [lunch],
              ),
            ],
          );
          final provider = _provider(editTransactionId: 'period');
          final subscription = container.listen(provider, (_, _) {});
          addTearDown(subscription.close);
          await pumpEventQueue();

          final state = container.read(provider).requireValue!;
          expect(state.isAmortization, isTrue);
          expect(state.mode, TransactionFormMode.expense);
          expect(state.initialValues.amount, '300');
          expect(state.initialValues.note, '旧备注');
          expect(
            state.initialValues.amortizationConfiguration?.recognitionCount,
            3,
          );
          expect(state.expenseCategoryId, 'lunch');
          expect(state.expenseRootId, 'food');
          expect(state.fromAccountId, 'cash');
          expect(state.amortizationDeferralAccountId, 'prepaid');

          final outcome = await container
              .read(provider.notifier)
              .submit(
                amountText: '300',
                feeText: '',
                noteText: '新备注',
                amortizationConfiguration:
                    state.initialValues.amortizationConfiguration,
              );

          expect(outcome, isA<SubmitSuccess>());
          final command = amortizationService.updates.single;
          expect(command.planId, plan.id);
          expect(command.total, plan.originalAmount);
          expect(command.recognitionAllocations, hasLength(1));
          expect(command.recognitionAllocations.single.accountId, 'lunch');
          expect(
            command.bookingRates.rateFor(currency),
            rates.rateFor(currency),
          );
          expect(command.note, isA<PatchSet<String?>>());
          expect(command.tagIds, isEmpty);
        },
      );
    }

    test(
      'uses the current transaction date for an omitted configuration',
      () async {
        final amortizationService = _FakeAmortizationPlanAppService();
        final container = _container(
          amortizationService: amortizationService,
          settlementAccounts: [_account('cash')],
          prepaidExpenseAccounts: [
            _account(
              'prepaid',
              profileKey: AccountProfileKind.prepaidExpense.key,
            ),
          ],
        );
        final viewModel = container.read(_provider().notifier);

        viewModel
          ..setExpenseScene(TransactionExpenseScene.amortization)
          ..setExpenseCategory(rootId: 'food', categoryId: 'lunch')
          ..setOccurredAt(DateTime(2026, 1, 31, 18, 30));

        final outcome = await viewModel.submit(amountText: '100', noteText: '');

        expect(outcome, isA<SubmitSuccess>());
        final command = amortizationService.commands.single;
        expect(command.cadenceUnit, AmortizationCadenceUnit.monthly);
        expect(command.cadenceInterval, 1);
        expect(command.recognitionCount, 1);
        expect(command.firstRecognitionAt, DateTime(2026, 2, 28));
      },
    );

    test('creates a transaction with the selected counterparty id', () async {
      final posting = _FakeTransactionPostingAppService();
      final orchestration = _FakeAdvanceOrchestrationAppService();
      final container = _container(
        postingService: posting,
        advanceOrchestrationService: orchestration,
        settlementAccounts: [_account('cash')],
        counterparties: const [CounterpartyView(id: 'cp-ziroom', name: '自如')],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setExpenseCategory(rootId: 'food', categoryId: 'lunch')
        ..setFromAccountId('cash')
        ..setCounterpartyId('cp-ziroom');

      final outcome = await viewModel.submit(amountText: '12.34', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      expect(
        orchestration.createSceneCommands.single.counterpartyId,
        'cp-ziroom',
      );
    });

    test('uses explicit category-led allocations in allocated mode', () async {
      final posting = _FakeTransactionPostingAppService();
      final orchestration = _FakeAdvanceOrchestrationAppService();
      final container = _container(
        postingService: posting,
        advanceOrchestrationService: orchestration,
        settlementAccounts: [_account('cash'), _account('bank')],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setExpenseCategory(rootId: 'food', categoryId: 'food')
        ..setFromAccountId('cash')
        ..useAllocatedEntry(
          const Money(minorUnits: 1000, currency: Currency.cny),
        )
        ..setCategoryAllocations(const [
          AccountAmountAllocation(
            accountId: 'food',
            amount: Money(minorUnits: 800, currency: Currency.cny),
          ),
          AccountAmountAllocation(
            accountId: 'travel',
            amount: Money(minorUnits: 700, currency: Currency.cny),
          ),
        ])
        ..setSettlementAllocations(const [
          AccountAmountAllocation(
            accountId: 'cash',
            amount: Money(minorUnits: 900, currency: Currency.cny),
          ),
          AccountAmountAllocation(
            accountId: 'bank',
            amount: Money(minorUnits: 600, currency: Currency.cny),
          ),
        ]);

      final outcome = await viewModel.submit(amountText: '15', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      final command = orchestration.createSceneCommands.single;
      expect(
        command.amount,
        const Money(minorUnits: 1500, currency: Currency.cny),
      );
      expect(
        command.categoryAllocations.map((item) => item.amount.minorUnits),
        [800, 700],
      );
      expect(
        command.settlementAllocations.map((item) => item.amount.minorUnits),
        [900, 600],
      );
    });

    test(
      'rejects allocated payment totals that do not match categories',
      () async {
        final posting = _FakeTransactionPostingAppService();
        final orchestration = _FakeAdvanceOrchestrationAppService();
        final container = _container(
          postingService: posting,
          advanceOrchestrationService: orchestration,
          settlementAccounts: [_account('cash')],
        );
        final viewModel = container.read(_provider().notifier);

        viewModel
          ..useAllocatedEntry(Money.zero(Currency.cny))
          ..setCategoryAllocations(const [
            AccountAmountAllocation(
              accountId: 'food',
              amount: Money(minorUnits: 1500, currency: Currency.cny),
            ),
          ])
          ..setSettlementAllocations(const [
            AccountAmountAllocation(
              accountId: 'cash',
              amount: Money(minorUnits: 1400, currency: Currency.cny),
            ),
          ]);

        final outcome = await viewModel.submit(amountText: '15', noteText: '');

        expect(outcome, isA<SubmitFailure>());
        expect(orchestration.createSceneCommands, isEmpty);
      },
    );

    test('switching allocated expense back to normal clears selections', () {
      final container = _container(settlementAccounts: [_account('cash')]);
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setExpenseCategory(rootId: 'food', categoryId: 'food')
        ..setFromAccountId('cash')
        ..useAllocatedEntry(
          const Money(minorUnits: 1000, currency: Currency.cny),
        )
        ..useNormalEntry();

      final state = container.read(_provider()).requireValue!;
      expect(state.entryMode, TransactionEntryMode.normal);
      expect(state.expenseCategoryId, isNull);
      expect(state.fromAccountId, isNull);
      expect(state.categoryAllocations, isEmpty);
      expect(state.settlementAllocations, isEmpty);
    });

    test(
      'defaults expense account from the selected category history',
      () async {
        final transactionQuery = _FakeTransactionQueryService({
          'lunch': 'bank',
        });
        final container = _container(
          transactionQueryService: transactionQuery,
          settlementAccounts: [_account('cash'), _account('bank')],
        );
        final viewModel = container.read(_provider().notifier);
        viewModel.setFromAccountId('cash');

        await viewModel.setExpenseCategory(rootId: 'food', categoryId: 'lunch');

        expect(transactionQuery.categoryIds, ['lunch']);
        expect(container.read(_provider()).requireValue!.fromAccountId, 'bank');
      },
    );

    test('does not replace an account selected while history loads', () async {
      final historyResult = Completer<String?>();
      final transactionQuery = _FakeTransactionQueryService.withLookup(
        (_) => historyResult.future,
      );
      final container = _container(
        transactionQueryService: transactionQuery,
        settlementAccounts: [_account('cash'), _account('bank')],
      );
      final viewModel = container.read(_provider().notifier);

      final defaultLookup = viewModel.setExpenseCategory(
        rootId: 'food',
        categoryId: 'lunch',
      );
      viewModel.setFromAccountId('cash');
      historyResult.complete('bank');
      await defaultLookup;

      expect(container.read(_provider()).requireValue!.fromAccountId, 'cash');
    });

    test('preserves the current account without usable history', () async {
      for (final historicalAccountId in <String?>[null, 'unavailable']) {
        final container = _container(
          transactionQueryService: _FakeTransactionQueryService({
            'lunch': historicalAccountId,
          }),
          settlementAccounts: [_account('cash')],
        );
        final viewModel = container.read(_provider().notifier);
        viewModel.setFromAccountId('cash');

        await viewModel.setExpenseCategory(rootId: 'food', categoryId: 'lunch');

        expect(container.read(_provider()).requireValue!.fromAccountId, 'cash');
      }
    });

    test('ignores a stale category history response', () async {
      final lunchResult = Completer<String?>();
      final travelResult = Completer<String?>();
      final transactionQuery = _FakeTransactionQueryService.withLookup(
        (categoryId) => switch (categoryId) {
          'lunch' => lunchResult.future,
          'travel' => travelResult.future,
          _ => Future<String?>.value(),
        },
      );
      final container = _container(
        transactionQueryService: transactionQuery,
        settlementAccounts: [_account('cash'), _account('bank')],
      );
      final viewModel = container.read(_provider().notifier);

      final lunchLookup = viewModel.setExpenseCategory(
        rootId: 'food',
        categoryId: 'lunch',
      );
      final travelLookup = viewModel.setExpenseCategory(
        rootId: 'travel',
        categoryId: 'travel',
      );
      travelResult.complete('bank');
      await travelLookup;
      lunchResult.complete('cash');
      await lunchLookup;

      final state = container.read(_provider()).requireValue!;
      expect(state.expenseCategoryId, 'travel');
      expect(state.fromAccountId, 'bank');
    });

    test('creates advance command when account is selected', () async {
      final posting = _FakeTransactionPostingAppService();
      final orchestration = _FakeAdvanceOrchestrationAppService();
      final container = _container(
        postingService: posting,
        advanceOrchestrationService: orchestration,
        settlementAccounts: [_account('cash')],
        advanceReceivableAccounts: [_account('company')],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setExpenseCategory(rootId: 'travel', categoryId: 'taxi')
        ..setFromAccountId('cash')
        ..setAdvanceAccountId('company');

      final outcome = await viewModel.submit(amountText: '20', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      final command = orchestration.createSceneCommands.single;
      expect(
        command.amount,
        const Money(minorUnits: 2000, currency: Currency.cny),
      );
      expect(command.settlementAllocations.single.accountId, 'cash');
      expect(command.categoryAllocations.single.accountId, 'taxi');
      final target = command.target as ItemizedAdvanceSceneTarget;
      expect(target.receivableAccountId, 'company');
      expect(target.scenario, AdvanceScenario.reimbursement);
    });

    for (final scenario in [
      (
        TransactionExpenseScene.reimbursement,
        AdvanceScenario.reimbursement,
        AdvanceTrackingMode.itemized,
      ),
      (
        TransactionExpenseScene.reimbursementAccount,
        AdvanceScenario.reimbursement,
        AdvanceTrackingMode.account,
      ),
      (
        TransactionExpenseScene.onBehalf,
        AdvanceScenario.onBehalf,
        AdvanceTrackingMode.itemized,
      ),
      (
        TransactionExpenseScene.onBehalfAccount,
        AdvanceScenario.onBehalf,
        AdvanceTrackingMode.account,
      ),
    ]) {
      test(
        'creates a full advance for ${scenario.$1.name} without amount input',
        () async {
          final posting = _FakeTransactionPostingAppService();
          final orchestration = _FakeAdvanceOrchestrationAppService();
          final container = _container(
            postingService: posting,
            advanceOrchestrationService: orchestration,
            settlementAccounts: [_account('cash')],
            advanceReceivableAccounts: [_account('company')],
          );
          final viewModel = container.read(_provider().notifier);

          viewModel
            ..setExpenseCategory(rootId: 'travel', categoryId: 'taxi')
            ..setFromAccountId('cash')
            ..setExpenseScene(scenario.$1)
            ..setAdvanceAccountId('company');

          final outcome = await viewModel.submit(
            amountText: '20',
            noteText: '',
          );

          expect(outcome, isA<SubmitSuccess>());
          final command = orchestration.createSceneCommands.single;
          expect(
            command.amount,
            const Money(minorUnits: 2000, currency: Currency.cny),
          );
          switch (scenario.$3) {
            case AdvanceTrackingMode.itemized:
              final target = command.target as ItemizedAdvanceSceneTarget;
              expect(target.scenario, scenario.$2);
            case AdvanceTrackingMode.account:
              final target = command.target as AccountAdvanceSceneTarget;
              expect(target.scenario, scenario.$2);
          }
        },
      );
    }

    test('computes AA self-borne shares across multiple categories', () async {
      final posting = _FakeTransactionPostingAppService();
      final orchestration = _FakeAdvanceOrchestrationAppService();
      final container = _container(
        postingService: posting,
        advanceOrchestrationService: orchestration,
        settlementAccounts: [_account('cash')],
        advanceReceivableAccounts: [_account('company')],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..useAllocatedEntry(
          const Money(minorUnits: 30000, currency: Currency.cny),
        )
        ..setCategoryAllocations(const [
          AccountAmountAllocation(
            accountId: 'food',
            amount: Money(minorUnits: 12000, currency: Currency.cny),
          ),
          AccountAmountAllocation(
            accountId: 'travel',
            amount: Money(minorUnits: 18000, currency: Currency.cny),
          ),
        ])
        ..setSettlementAllocations(const [
          AccountAmountAllocation(
            accountId: 'cash',
            amount: Money(minorUnits: 30000, currency: Currency.cny),
          ),
        ])
        ..setAdvanceAccountId('company')
        ..setAdvanceScenario(AdvanceScenario.aa)
        ..setAaPeopleCount(3);

      final outcome = await viewModel.submit(amountText: '300', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      final command = orchestration.createSceneCommands.single;
      expect(
        command.categoryAllocations.map((item) => item.amount.minorUnits),
        [12000, 18000],
      );
      final target = command.target as ItemizedAdvanceSceneTarget;
      expect(target.scenario, AdvanceScenario.aa);
      expect(target.aaPeopleCount, 3);
    });

    test('creates an account-managed AA advance', () async {
      final posting = _FakeTransactionPostingAppService();
      final orchestration = _FakeAdvanceOrchestrationAppService();
      final container = _container(
        postingService: posting,
        advanceOrchestrationService: orchestration,
        settlementAccounts: [_account('cash')],
        advanceReceivableAccounts: [_account('company')],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setExpenseCategory(rootId: 'travel', categoryId: 'taxi')
        ..setFromAccountId('cash')
        ..setExpenseScene(TransactionExpenseScene.aaAccount)
        ..setAdvanceAccountId('company')
        ..setAaPeopleCount(3);

      final outcome = await viewModel.submit(amountText: '30', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      final command = orchestration.createSceneCommands.single;
      final target = command.target as AccountAdvanceSceneTarget;
      expect(target.scenario, AdvanceScenario.aa);
      expect(target.aaPeopleCount, 3);
    });

    test(
      'rounds AA per-person up and assigns category remainder to the last row',
      () async {
        final posting = _FakeTransactionPostingAppService();
        final orchestration = _FakeAdvanceOrchestrationAppService();
        final container = _container(
          postingService: posting,
          advanceOrchestrationService: orchestration,
          settlementAccounts: [_account('cash')],
          advanceReceivableAccounts: [_account('company')],
        );
        final viewModel = container.read(_provider().notifier);

        viewModel
          ..useAllocatedEntry(
            const Money(minorUnits: 10000, currency: Currency.cny),
          )
          ..setCategoryAllocations(const [
            AccountAmountAllocation(
              accountId: 'food',
              amount: Money(minorUnits: 4000, currency: Currency.cny),
            ),
            AccountAmountAllocation(
              accountId: 'travel',
              amount: Money(minorUnits: 6000, currency: Currency.cny),
            ),
          ])
          ..setSettlementAllocations(const [
            AccountAmountAllocation(
              accountId: 'cash',
              amount: Money(minorUnits: 10000, currency: Currency.cny),
            ),
          ])
          ..setAdvanceAccountId('company')
          ..setAdvanceScenario(AdvanceScenario.aa)
          ..setAaPeopleCount(3);

        final outcome = await viewModel.submit(amountText: '100', noteText: '');

        expect(outcome, isA<SubmitSuccess>());
        final command = orchestration.createSceneCommands.single;
        final target = command.target as ItemizedAdvanceSceneTarget;
        expect(target.aaPeopleCount, 3);
        expect(target.scenario, AdvanceScenario.aa);
        expect(command.categoryAllocations.map((item) => item.amount), [
          const Money(minorUnits: 4000, currency: Currency.cny),
          const Money(minorUnits: 6000, currency: Currency.cny),
        ]);
      },
    );

    test(
      'loads AA headcount from its orchestration case while editing',
      () async {
        final container = _container(
          editTransactionId: 'aa-1',
          editDetail: _aaAdvanceDetail(),
          editAdvanceCase: const AdvanceCase(
            id: 'aa-1',
            scenario: AdvanceScenario.aa,
            trackingMode: AdvanceTrackingMode.itemized,
            aaPeopleCount: 9,
          ),
          accountsById: {
            'food': _account('food', type: AccountType.expense),
            'cash': _account('cash'),
            'company': _account('company'),
          },
          settlementAccounts: [_account('cash')],
          advanceReceivableAccounts: [_account('company')],
        );

        final state = container
            .read(_provider(editTransactionId: 'aa-1'))
            .requireValue!;

        expect(state.expenseScene, TransactionExpenseScene.aa);
        expect(state.aaPeopleCount, 9);
      },
    );

    test('creates income command', () async {
      final posting = _FakeTransactionPostingAppService();
      final container = _container(
        postingService: posting,
        settlementAccounts: [_account('bank')],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setMode(TransactionFormMode.income)
        ..setIncomeCategory(rootId: 'salary', categoryId: 'salary')
        ..setToAccountId('bank')
        ..setExcludeStats(true);

      final outcome = await viewModel.submit(amountText: '88', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      final command = posting.incomeCommands.single;
      expect(
        command.amount,
        const Money(minorUnits: 8800, currency: Currency.cny),
      );
      expect(command.categoryAllocations.single.accountId, 'salary');
      expect(command.settlementAllocations.single.accountId, 'bank');
      expect(command.isExcludedFromStats, true);
    });

    test('creates income with multiple categories and accounts', () async {
      final posting = _FakeTransactionPostingAppService();
      final container = _container(
        postingService: posting,
        settlementAccounts: [_account('bank'), _account('cash')],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setMode(TransactionFormMode.income)
        ..setIncomeCategory(rootId: 'salary', categoryId: 'salary')
        ..setToAccountId('bank')
        ..useAllocatedEntry(
          const Money(minorUnits: 1000, currency: Currency.cny),
        )
        ..setCategoryAllocations(const [
          AccountAmountAllocation(
            accountId: 'salary',
            amount: Money(minorUnits: 800, currency: Currency.cny),
          ),
          AccountAmountAllocation(
            accountId: 'bonus',
            amount: Money(minorUnits: 700, currency: Currency.cny),
          ),
        ])
        ..setSettlementAllocations(const [
          AccountAmountAllocation(
            accountId: 'bank',
            amount: Money(minorUnits: 900, currency: Currency.cny),
          ),
          AccountAmountAllocation(
            accountId: 'cash',
            amount: Money(minorUnits: 600, currency: Currency.cny),
          ),
        ]);

      final outcome = await viewModel.submit(amountText: '15', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      final command = posting.incomeCommands.single;
      expect(command.categoryAllocations.map((item) => item.accountId), [
        'salary',
        'bonus',
      ]);
      expect(
        command.categoryAllocations.map((item) => item.amount.minorUnits),
        [800, 700],
      );
      expect(command.settlementAllocations.map((item) => item.accountId), [
        'bank',
        'cash',
      ]);
      expect(
        command.settlementAllocations.map((item) => item.amount.minorUnits),
        [900, 600],
      );
    });

    test(
      'defaults income account from the selected category history',
      () async {
        final transactionQuery = _FakeTransactionQueryService({
          'salary': 'bank',
        });
        final container = _container(
          transactionQueryService: transactionQuery,
          settlementAccounts: [_account('cash'), _account('bank')],
        );
        final viewModel = container.read(_provider().notifier);
        viewModel
          ..setMode(TransactionFormMode.income)
          ..setToAccountId('cash');

        await viewModel.setIncomeCategory(
          rootId: 'salary',
          categoryId: 'salary',
        );

        expect(transactionQuery.categoryIds, ['salary']);
        expect(container.read(_provider()).requireValue!.toAccountId, 'bank');
      },
    );

    test('creates transfer command', () async {
      final posting = _FakeTransactionPostingAppService();
      final container = _container(
        postingService: posting,
        settlementAccounts: [_account('cash'), _account('bank')],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setMode(TransactionFormMode.transfer)
        ..setFromAccountId('cash')
        ..setToAccountId('bank')
        ..setCounterpartyId('cp-ziroom');

      final outcome = await viewModel.submit(
        amountText: '50',
        feeText: '3',
        discountText: '2',
        noteText: '',
      );

      expect(outcome, isA<SubmitSuccess>());
      final command = posting.transferCommands.single;
      expect(command.outgoingAllocations.single.accountId, 'cash');
      expect(command.incomingAllocations.single.accountId, 'bank');
      expect(
        command.feeAmount,
        const Money(minorUnits: 300, currency: Currency.cny),
      );
      expect(
        command.discountAmount,
        const Money(minorUnits: 200, currency: Currency.cny),
      );
      expect(command.counterpartyId, 'cp-ziroom');
    });

    for (final baseOutgoing in [true, false]) {
      for (final hasQuote in [true, false]) {
        test(
          'base-currency transfer derives its rate from principals baseOutgoing=$baseOutgoing hasQuote=$hasQuote',
          () async {
            final posting = _FakeTransactionPostingAppService();
            final container = _container(
              postingService: posting,
              settlementAccounts: [
                _account('cash'),
                _account('bank', currency: Currency.usd),
              ],
              bookingQuotes: Stream.value((
                checkedAt: null,
                quotes: {
                  if (hasQuote)
                    Currency.usd: (
                      currency: Currency.usd,
                      date: DateTime(2026),
                      source: DataProvider.safe,
                      cnyPerUnit: BookingRates.decodeRate('7'),
                    ),
                },
              )),
            );
            final provider = _provider();
            final subscription = container.listen(provider, (_, _) {});
            addTearDown(subscription.close);
            final model = container.read(provider.notifier)
              ..setMode(TransactionFormMode.transfer)
              ..setFromAccountId(baseOutgoing ? 'cash' : 'bank')
              ..setToAccountId(baseOutgoing ? 'bank' : 'cash');
            await container.pump();
            await container.read(bookingQuotesProvider.future);
            await container.pump();
            if (hasQuote) {
              expect(
                container
                    .read(provider)
                    .requireValue!
                    .rateDraft
                    .quotes[Currency.usd]!
                    .rate,
                BookingRates.decodeRate('7'),
              );
            }

            final outcome = await model.submit(
              amountText: baseOutgoing ? '720' : '100',
              incomingText: baseOutgoing ? '100' : '720',
              feeText: '3',
              discountText: '2',
              noteText: '',
            );

            expect(outcome, isA<SubmitSuccess>());
            final command = posting.transferCommands.single;
            expect(
              command.bookingRates.rateFor(Currency.usd),
              BookingRates.decodeRate('36/5'),
            );
            expect(
              command.bookingRates.book(command.amount).baseAmount,
              Money.parse('720', currency: Currency.cny),
            );
            expect(
              command.bookingRates.book(command.incomingAmount!).baseAmount,
              Money.parse('720', currency: Currency.cny),
            );

            expect(
              await model.submit(
                amountText: baseOutgoing ? '735' : '100',
                incomingText: baseOutgoing ? '100' : '735',
                noteText: '',
              ),
              isA<SubmitSuccess>(),
            );
            expect(
              posting.transferCommands.last.bookingRates.rateFor(Currency.usd),
              BookingRates.decodeRate('147/20'),
            );
          },
        );
      }
    }

    test(
      'derives a transfer rate for a non-CNY base and zero-decimal foreign currency',
      () async {
        final posting = _FakeTransactionPostingAppService();
        final container = _container(
          baseCurrency: Currency.usd,
          postingService: posting,
          settlementAccounts: [
            _account('cash', currency: Currency.jpy),
            _account('bank', currency: Currency.usd),
          ],
        );
        final model = container.read(_provider().notifier)
          ..setMode(TransactionFormMode.transfer)
          ..setFromAccountId('cash')
          ..setToAccountId('bank');

        expect(
          await model.submit(
            amountText: '10800',
            incomingText: '72',
            noteText: '',
          ),
          isA<SubmitSuccess>(),
        );
        final rates = posting.transferCommands.single.bookingRates;
        expect(rates.rateFor(Currency.usd), BookingRates.decodeRate('1'));
        expect(rates.rateFor(Currency.jpy), BookingRates.decodeRate('1/150'));
      },
    );

    test(
      'base-currency transfer rejects invalid incoming amounts before deriving a rate',
      () async {
        final posting = _FakeTransactionPostingAppService();
        final container = _container(
          postingService: posting,
          settlementAccounts: [
            _account('cash'),
            _account('bank', currency: Currency.usd),
          ],
        );
        final model = container.read(_provider().notifier)
          ..setMode(TransactionFormMode.transfer)
          ..setFromAccountId('cash')
          ..setToAccountId('bank');
        for (final incoming in [null, '', 'invalid', '0', '-100']) {
          expect(
            await model.submit(
              amountText: '720',
              incomingText: incoming,
              noteText: '',
            ),
            isA<SubmitFailure>(),
          );
        }
        expect(posting.transferCommands, isEmpty);
      },
    );

    test(
      'editing a base-currency transfer derives its rate from the edited principals',
      () async {
        final editing = _FakeTransactionEditAppService();
        final cny = Money.parse('700', currency: Currency.cny);
        final usd = Money.parse('100', currency: Currency.usd);
        final accounts = [
          _account('cash'),
          _account('bank', currency: Currency.usd),
        ];
        final container = _container(
          editService: editing,
          editTransactionId: 'transfer-1',
          settlementAccounts: accounts,
          accountsById: {for (final account in accounts) account.id: account},
          editDetail: _transferTransactionDetail(
            primaryAmount: cny,
            bookingRates: BookingRates(Currency.cny, {
              Currency.usd: BookingRates.decodeRate('7'),
            }),
            overrideLines: [
              TransactionLine(
                id: 'transfer-out',
                transactionId: 'transfer-1',
                lineNo: 1,
                role: TransactionRole.settlementOut,
                accountId: 'cash',
                amount: cny,
                baseAmount: cny,
              ),
              TransactionLine(
                id: 'transfer-in',
                transactionId: 'transfer-1',
                lineNo: 2,
                role: TransactionRole.settlementIn,
                accountId: 'bank',
                amount: usd,
                baseAmount: cny,
              ),
            ],
          ),
        );
        final model = container.read(
          _provider(editTransactionId: 'transfer-1').notifier,
        );
        model.setBookingRate(Currency.usd, BookingRates.decodeRate('8'));

        expect(
          await model.submit(
            amountText: '720',
            incomingText: '100',
            noteText: '',
          ),
          isA<SubmitSuccess>(),
        );
        expect(
          editing.transferCommands.single.bookingRates!.rateFor(Currency.usd),
          BookingRates.decodeRate('36/5'),
        );
      },
    );

    test(
      'editing a cross-currency transfer restores both principals and historical rates',
      () async {
        final editing = _FakeTransactionEditAppService();
        final usd = Money.parse('108', currency: Currency.usd);
        final eur = Money.parse('100', currency: Currency.eur);
        final rates = BookingRates(Currency.cny, {
          Currency.usd: BookingRates.decodeRate('361/54'),
          Currency.eur: BookingRates.decodeRate('723/100'),
        });
        final accounts = [
          _account('cash', currency: Currency.usd),
          _account('bank', currency: Currency.eur),
        ];
        final lines = [
          TransactionLine(
            id: 'transfer-out',
            transactionId: 'transfer-1',
            lineNo: 1,
            role: TransactionRole.settlementOut,
            accountId: 'cash',
            amount: usd,
            baseAmount: Money.parse('722', currency: Currency.cny),
          ),
          TransactionLine(
            id: 'transfer-in',
            transactionId: 'transfer-1',
            lineNo: 2,
            role: TransactionRole.settlementIn,
            accountId: 'bank',
            amount: eur,
            baseAmount: Money.parse('723', currency: Currency.cny),
          ),
        ];
        final container = _container(
          editService: editing,
          editTransactionId: 'transfer-1',
          editDetail: _transferTransactionDetail(
            overrideLines: lines,
            primaryAmount: usd,
            baseAmount: Money.parse('722', currency: Currency.cny),
            bookingRates: rates,
          ),
          accountsById: {for (final account in accounts) account.id: account},
          settlementAccounts: accounts,
        );
        addTearDown(container.dispose);

        final state = container
            .read(_provider(editTransactionId: 'transfer-1'))
            .requireValue!;
        expect(state.initialValues.amount, '108');
        expect(state.incomingPrincipal, eur);
        expect(state.originalCurrency, Currency.usd);
        expect(state.transferCurrency(incoming: true), Currency.eur);
        expect(
          state.bookingRates.rateFor(Currency.usd),
          BookingRates.decodeRate('361/54'),
        );
        expect(
          state.bookingRates.rateFor(Currency.eur),
          BookingRates.decodeRate('723/100'),
        );
        final outcome = await container
            .read(_provider(editTransactionId: 'transfer-1').notifier)
            .submit(amountText: '108', incomingText: '100', noteText: '');
        expect(outcome, isA<SubmitSuccess>());
        expect(
          editing.transferCommands.single.bookingRates!.rates,
          rates.rates,
        );
      },
    );

    test(
      'editing a split transfer keeps both sides and rejects a mismatched principal',
      () async {
        final editing = _FakeTransactionEditAppService();
        final accounts = [
          for (final id in ['cash', 'cash2', 'bank', 'bank2']) _account(id),
        ];
        final lines = [
          for (final (i, id) in accounts.indexed)
            TransactionLine(
              id: 'line-$i',
              transactionId: 'transfer-1',
              lineNo: i + 1,
              role: i < 2
                  ? TransactionRole.settlementOut
                  : TransactionRole.settlementIn,
              accountId: id.id,
              amount: Money(
                minorUnits: [700, 1300, 1500, 500][i],
                currency: Currency.cny,
              ),
            ),
        ];
        final detail = _transferTransactionDetail(overrideLines: lines);
        final container = _container(
          editService: editing,
          editTransactionId: 'transfer-1',
          editDetail: detail,
          accountsById: {for (final a in accounts) a.id: a},
          settlementAccounts: accounts,
        );
        final notifier = container.read(
          _provider(editTransactionId: 'transfer-1').notifier,
        );
        expect(
          await notifier.submit(amountText: '21', noteText: ''),
          isA<SubmitFailure>(),
        );
        expect(editing.transferCommands, isEmpty);
        expect(
          await notifier.submit(amountText: '20', noteText: '备注'),
          isA<SubmitSuccess>(),
        );
        final cmd = editing.transferCommands.single;
        expect(
          cmd.outgoingAllocations!.map(
            (a) => (a.accountId, a.amount.minorUnits),
          ),
          [('cash', 700), ('cash2', 1300)],
        );
        expect(
          cmd.incomingAllocations!.map(
            (a) => (a.accountId, a.amount.minorUnits),
          ),
          [('bank', 1500), ('bank2', 500)],
        );
      },
    );

    test('loads and clears a transfer fee while editing', () async {
      final editService = _FakeTransactionEditAppService();
      final container = _container(
        editService: editService,
        editTransactionId: 'transfer-1',
        editDetail: _transferTransactionDetail(),
        accountsById: {'cash': _account('cash'), 'bank': _account('bank')},
        settlementAccounts: [_account('cash'), _account('bank')],
      );
      final provider = _provider(editTransactionId: 'transfer-1');

      final state = container.read(provider).requireValue!;
      expect(state.initialValues.fee, '3');
      expect(state.initialValues.discount, '2');

      final outcome = await container
          .read(provider.notifier)
          .submit(
            amountText: '20',
            feeText: '',
            discountText: '',
            noteText: '',
          );

      expect(outcome, isA<SubmitSuccess>());
      final command = editService.transferCommands.single;
      expect(command.feeAmount, Money.zero(Currency.cny));
      expect(command.discountAmount, Money.zero(Currency.cny));
    });

    test('sets a transfer fee while editing', () async {
      final editService = _FakeTransactionEditAppService();
      final container = _container(
        editService: editService,
        editTransactionId: 'transfer-1',
        editDetail: _transferTransactionDetail(),
        accountsById: {'cash': _account('cash'), 'bank': _account('bank')},
        settlementAccounts: [_account('cash'), _account('bank')],
      );

      final outcome = await container
          .read(_provider(editTransactionId: 'transfer-1').notifier)
          .submit(amountText: '20', feeText: '5', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      expect(
        editService.transferCommands.single.feeAmount,
        const Money(minorUnits: 500, currency: Currency.cny),
      );
    });

    test('does not modify a transfer fee when fee text is omitted', () async {
      final editService = _FakeTransactionEditAppService();
      final container = _container(
        editService: editService,
        editTransactionId: 'transfer-1',
        editDetail: _transferTransactionDetail(),
        accountsById: {'cash': _account('cash'), 'bank': _account('bank')},
        settlementAccounts: [_account('cash'), _account('bank')],
      );

      final outcome = await container
          .read(_provider(editTransactionId: 'transfer-1').notifier)
          .submit(amountText: '20', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      expect(editService.transferCommands.single.feeAmount, isNull);
    });

    test('rejects a negative transfer fee before posting', () async {
      final posting = _FakeTransactionPostingAppService();
      final container = _container(
        postingService: posting,
        settlementAccounts: [_account('cash'), _account('bank')],
      );
      final viewModel = container.read(_provider().notifier);
      viewModel
        ..setMode(TransactionFormMode.transfer)
        ..setFromAccountId('cash')
        ..setToAccountId('bank');

      final outcome = await viewModel.submit(
        amountText: '50',
        feeText: '-1',
        noteText: '',
      );

      expect(outcome, isA<SubmitFailure>());
      expect(posting.transferCommands, isEmpty);
    });

    test('rejects transfer discount above the transfer amount', () async {
      final posting = _FakeTransactionPostingAppService();
      final container = _container(
        postingService: posting,
        settlementAccounts: [_account('cash'), _account('bank')],
      );
      final viewModel = container.read(_provider().notifier);
      viewModel
        ..setMode(TransactionFormMode.transfer)
        ..setFromAccountId('cash')
        ..setToAccountId('bank');

      final outcome = await viewModel.submit(
        amountText: '50',
        discountText: '51',
        noteText: '',
      );

      expect(outcome, isA<SubmitFailure>());
      expect(posting.transferCommands, isEmpty);
    });

    test('creates borrowing command', () async {
      final posting = _FakeTransactionPostingAppService();
      final container = _container(
        postingService: posting,
        fundAccounts: [_account('bank')],
        liabilityAccounts: [_account('loan', type: AccountType.liability)],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setMode(TransactionFormMode.borrowing)
        ..setLiabilityAccountId('loan')
        ..setToAccountId('bank');

      final outcome = await viewModel.submit(amountText: '100', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      final command = posting.borrowingCommands.single;
      expect(command.liabilityAccountId, 'loan');
      expect(command.receiveAccountId, 'bank');
    });

    test(
      'creates lending with a fund and ordinary receivable account',
      () async {
        final posting = _FakeTransactionPostingAppService();
        final container = _container(
          postingService: posting,
          fundAccounts: [_account('cash')],
          advanceReceivableAccounts: [_account('advance')],
          ordinaryReceivableAccounts: [_account('receivable')],
        );
        final viewModel = container.read(_provider().notifier);

        viewModel
          ..setMode(TransactionFormMode.lending)
          ..setFromAccountId('cash')
          ..setOrdinaryReceivableAccountId('receivable');

        final outcome = await viewModel.submit(amountText: '100', noteText: '');

        expect(outcome, isA<SubmitSuccess>());
        final command = posting.lendingCommands.single;
        expect(command.paidFromAccountId, 'cash');
        expect(command.receivableAccountId, 'receivable');
      },
    );

    test(
      'uses the deposit relation scene with the lending primitive',
      () async {
        final posting = _FakeTransactionPostingAppService();
        final orchestration = _FakeAdvanceOrchestrationAppService();
        final container = _container(
          postingService: posting,
          advanceOrchestrationService: orchestration,
          fundAccounts: [_account('cash')],
          ordinaryReceivableAccounts: [_account('deposit')],
        );
        final viewModel = container.read(_provider().notifier);

        viewModel.setRelationScene(TransactionRelationScene.deposit);
        expect(viewModel.state.requireValue!.mode, TransactionFormMode.lending);
        expect(
          viewModel.state.requireValue!.relationScene,
          TransactionRelationScene.deposit,
        );
        viewModel
          ..setFromAccountId('cash')
          ..setOrdinaryReceivableAccountId('deposit');

        final outcome = await viewModel.submit(
          amountText: '1000',
          noteText: '租房押金',
        );

        expect(outcome, isA<SubmitSuccess>());
        final command = posting.lendingCommands.single;
        expect(command.paidFromAccountId, 'cash');
        expect(command.receivableAccountId, 'deposit');
        expect(command.note, '租房押金');
        expect(orchestration.createSceneCommands, isEmpty);
      },
    );

    test('uses a receivable account as a daily expense account', () async {
      final posting = _FakeTransactionPostingAppService();
      final orchestration = _FakeAdvanceOrchestrationAppService();
      final container = _container(
        postingService: posting,
        advanceOrchestrationService: orchestration,
        settlementAccounts: [_account('cash')],
        ordinaryReceivableAccounts: [_receivableAccount('deposit')],
      );
      final viewModel = container.read(_provider().notifier);

      viewModel
        ..setExpenseCategory(rootId: 'rental', categoryId: 'deduction')
        ..setFromAccountId('deposit');

      final outcome = await viewModel.submit(
        amountText: '200',
        noteText: '家具破损扣除押金',
      );

      expect(outcome, isA<SubmitSuccess>());
      final command = orchestration.createSceneCommands.single;
      expect(command.settlementAllocations.single.accountId, 'deposit');
      expect(
        command.settlementAllocations.single.amount,
        const Money(minorUnits: 20000, currency: Currency.cny),
      );
    });

    test('loads and submits a lending edit', () async {
      final editService = _FakeTransactionEditAppService();
      final detail = _lendingTransactionDetail();
      final container = _container(
        editService: editService,
        editTransactionId: 'lending-1',
        editDetail: detail,
        accountsById: {
          'cash': _account('cash'),
          'receivable': _account('receivable'),
        },
        fundAccounts: [_account('cash')],
        ordinaryReceivableAccounts: [_account('receivable')],
      );
      final provider = _provider(editTransactionId: 'lending-1');

      final state = container.read(provider).requireValue!;
      expect(state.mode, TransactionFormMode.lending);
      expect(state.fromAccountId, 'cash');
      expect(state.ordinaryReceivableAccountId, 'receivable');

      final outcome = await container
          .read(provider.notifier)
          .submit(amountText: '50', noteText: 'loan note');

      expect(outcome, isA<SubmitSuccess>());
      final command = editService.lendingCommands.single;
      expect(command.transactionId, 'lending-1');
      expect(
        command.amount,
        const Money(minorUnits: 5000, currency: Currency.cny),
      );
      expect(command.paidFromAccountId, 'cash');
      expect(command.receivableAccountId, 'receivable');
      expect(command.note, isA<PatchSet<String?>>());
      expect((command.note as PatchSet<String?>).value, 'loan note');
    });

    test(
      'returns failure and skips service when command state is incomplete',
      () async {
        final posting = _FakeTransactionPostingAppService();
        final orchestration = _FakeAdvanceOrchestrationAppService();
        final container = _container(
          postingService: posting,
          advanceOrchestrationService: orchestration,
          settlementAccounts: [_account('cash')],
        );
        final viewModel = container.read(_provider().notifier);

        final outcome = await viewModel.submit(
          amountText: '12.00',
          noteText: '',
        );

        expect(outcome, isA<SubmitFailure>());
        final failure = outcome as SubmitFailure;
        expect(
          failure.error.code,
          LedgerErrorCode.transactionInvalidCommand.code,
        );
        expect(failure.error.message, '请选择支出分类');
        expect(orchestration.createSceneCommands, isEmpty);
      },
    );

    test('maps business exceptions to submit failure', () async {
      final orchestration = _FakeAdvanceOrchestrationAppService(
        exception: BusinessException(
          LedgerErrorCode.accountInvalidRole,
          message: '账户不能用于当前交易。',
        ),
      );
      final container = _container(
        advanceOrchestrationService: orchestration,
        settlementAccounts: [_account('cash')],
      );
      final viewModel = container.read(_provider().notifier);
      _fillValidDailyExpense(viewModel);

      final outcome = await viewModel.submit(amountText: '12.00', noteText: '');

      expect(outcome, isA<SubmitFailure>());
      final failure = outcome as SubmitFailure;
      expect(failure.error.code, LedgerErrorCode.accountInvalidRole.code);
      expect(failure.error.message, '账户不能用于当前交易。');
      expect(container.read(_provider()).requireValue!.submitting, false);
    });

    test('rethrows unexpected exceptions after resetting submitting', () async {
      final unexpected = StateError('unexpected');
      final orchestration = _FakeAdvanceOrchestrationAppService(
        exception: unexpected,
      );
      final container = _container(
        advanceOrchestrationService: orchestration,
        settlementAccounts: [_account('cash')],
      );
      final viewModel = container.read(_provider().notifier);
      _fillValidDailyExpense(viewModel);

      await expectLater(
        () => viewModel.submit(amountText: '12.00', noteText: ''),
        throwsA(same(unexpected)),
      );
      expect(container.read(_provider()).requireValue!.submitting, false);
    });

    test('keeps the loaded edit snapshot while choices change', () {
      final detail = _transactionDetail();
      final container = _container(
        editTransactionId: 'tx-1',
        editDetail: detail,
        accountsById: {
          'cash': _account('cash'),
          'food': _account('food', type: AccountType.expense),
        },
        settlementAccounts: [_account('cash')],
      );
      final viewModel = container.read(
        _provider(editTransactionId: 'tx-1').notifier,
      );

      viewModel.setToAccountId('cash');

      final state = container
          .read(_provider(editTransactionId: 'tx-1'))
          .requireValue!;
      expect(state.initialValues.amount, '12.34');
      expect(state.expenseCategoryId, 'food');
      expect(state.toAccountId, 'cash');
    });

    test('does not load a category account default while editing', () async {
      final transactionQuery = _FakeTransactionQueryService({'food': 'bank'});
      final container = _container(
        transactionQueryService: transactionQuery,
        editTransactionId: 'tx-1',
        editDetail: _transactionDetail(),
        accountsById: {
          'cash': _account('cash'),
          'food': _account('food', type: AccountType.expense),
        },
        settlementAccounts: [_account('cash'), _account('bank')],
      );
      final viewModel = container.read(
        _provider(editTransactionId: 'tx-1').notifier,
      );

      await viewModel.setExpenseCategory(rootId: 'food', categoryId: 'food');

      expect(transactionQuery.categoryIds, isEmpty);
      expect(
        container
            .read(_provider(editTransactionId: 'tx-1'))
            .requireValue!
            .fromAccountId,
        'cash',
      );
    });

    test('submits ordinary expense conversion through orchestration', () async {
      final editService = _FakeTransactionEditAppService();
      final orchestration = _FakeAdvanceOrchestrationAppService();
      final container = _container(
        editService: editService,
        advanceOrchestrationService: orchestration,
        editTransactionId: 'tx-1',
        editDetail: _transactionDetail(),
        accountsById: {
          'cash': _account('cash'),
          'food': _account('food', type: AccountType.expense),
          'company': _account('company'),
        },
        settlementAccounts: [_account('cash')],
        advanceReceivableAccounts: [_account('company')],
      );
      final viewModel = container.read(
        _provider(editTransactionId: 'tx-1').notifier,
      );

      viewModel
        ..setExpenseCategory(rootId: 'travel', categoryId: 'hotel')
        ..setFromAccountId('cash')
        ..setExpenseScene(TransactionExpenseScene.reimbursement)
        ..setAdvanceAccountId('company');

      final outcome = await viewModel.submit(amountText: '30', noteText: '');

      expect(outcome, isA<SubmitSuccess>());
      final command = orchestration.expenseSceneCommands.single;
      expect(command.transactionId, 'tx-1');
      final target = command.target as ItemizedAdvanceSceneTarget;
      expect(target.receivableAccountId, 'company');
      expect(command.categoryAllocations!.single.accountId, 'hotel');
    });

    test('saves a loaded daily expense without changing its fields', () async {
      final editService = _FakeTransactionEditAppService();
      final orchestration = _FakeAdvanceOrchestrationAppService();
      final container = _container(
        editService: editService,
        advanceOrchestrationService: orchestration,
        editTransactionId: 'tx-1',
        editDetail: _transactionDetail(),
        accountsById: {
          'cash': _account('cash'),
          'food': _account('food', type: AccountType.expense),
        },
        settlementAccounts: [_account('cash')],
      );
      final viewModel = container.read(
        _provider(editTransactionId: 'tx-1').notifier,
      );

      final outcome = await viewModel.submit(
        amountText: '12.34',
        noteText: 'note',
      );

      expect(outcome, isA<SubmitSuccess>());
      final command = orchestration.expenseSceneCommands.single;
      expect(command.target, isA<OrdinaryExpenseSceneTarget>());
      expect(command.transactionId, 'tx-1');
      expect(
        command.amount,
        const Money(minorUnits: 1234, currency: Currency.cny),
      );
      expect(command.settlementAllocations!.single.accountId, 'cash');
      expect(command.categoryAllocations!.single.accountId, 'food');
      expect(command.note, isA<PatchSet<String?>>());
      expect((command.note as PatchSet<String?>).value, 'note');
    });

    test(
      'loads and updates the counterparty through the edit command',
      () async {
        final editService = _FakeTransactionEditAppService();
        final orchestration = _FakeAdvanceOrchestrationAppService();
        final container = _container(
          editService: editService,
          advanceOrchestrationService: orchestration,
          editTransactionId: 'tx-1',
          editDetail: _transactionDetail(counterpartyId: 'cp-ziroom'),
          accountsById: {
            'cash': _account('cash'),
            'food': _account('food', type: AccountType.expense),
          },
          settlementAccounts: [_account('cash')],
        );
        final viewModel = container.read(
          _provider(editTransactionId: 'tx-1').notifier,
        );
        expect(
          container
              .read(_provider(editTransactionId: 'tx-1'))
              .requireValue!
              .counterpartyId,
          'cp-ziroom',
        );

        viewModel.setCounterpartyId(null);
        final outcome = await viewModel.submit(
          amountText: '12.34',
          noteText: 'note',
        );

        expect(outcome, isA<SubmitSuccess>());
        expect(
          orchestration.expenseSceneCommands.single.counterpartyId,
          isA<PatchClear<String?>>(),
        );
      },
    );

    test('deletes transaction through action outcome', () async {
      final editService = _FakeTransactionEditAppService();
      final container = _container(editService: editService);
      final viewModel = container.read(_provider().notifier);

      final outcome = await viewModel.deleteTransaction('tx-1');

      expect(outcome, isA<UiActionSuccess<void>>());
      expect(editService.deletedTransactionIds, ['tx-1']);
      expect(container.read(_provider()).requireValue!.submitting, false);
    });
  });
}

TransactionFormViewModelProvider _provider({String? editTransactionId}) {
  return transactionFormViewModelProvider(editTransactionId: editTransactionId);
}

ProviderContainer _container({
  Currency baseCurrency = Currency.cny,
  Stream<ExchangeQuoteSnapshot>? bookingQuotes,
  TransactionPostingAppService? postingService,
  TransactionEditAppService? editService,
  AdvanceOrchestrationAppService? advanceOrchestrationService,
  AdvanceCaseRepository? advanceCaseRepository,
  AdvanceCase? editAdvanceCase,
  TransactionQueryService? transactionQueryService,
  String? editTransactionId,
  TransactionReadModel? editDetail,
  Map<String, Account> accountsById = const {},
  List<Account> settlementAccounts = const [],
  List<Account> fundAccounts = const [],
  List<Account> liabilityAccounts = const [],
  List<Account> advanceReceivableAccounts = const [],
  List<Account> ordinaryReceivableAccounts = const [],
  List<Account> prepaidExpenseAccounts = const [],
  List<Account> deferredIncomeAccounts = const [],
  List<CategoryNode> expenseTree = const [],
  List<CategoryNode> incomeTree = const [],
  List<CounterpartyView> counterparties = const [],
  ConsumptionInstallmentAppService? installmentService,
  AmortizationPlanAppService? amortizationService,
  AmortizationPlan? amortizationPlan,
  TransactionReadModel? amortizationInitialDetail,
  Set<String> amortizationInitialTagIds = const {},
}) {
  final container = ProviderContainer(
    overrides: [
      testLedgerConfigurationOverride(baseCurrency),
      bookSelectionTestOverride,
      bookListTestOverride,
      bookingQuotesProvider.overrideWith(
        (ref) => bookingQuotes ?? Stream.value((checkedAt: null, quotes: {})),
      ),
      transactionPostingAppServiceProvider.overrideWith(
        (ref) => postingService ?? _FakeTransactionPostingAppService(),
      ),
      transactionEditAppServiceProvider.overrideWith(
        (ref) => editService ?? _FakeTransactionEditAppService(),
      ),
      advanceOrchestrationAppServiceProvider.overrideWithValue(
        advanceOrchestrationService ?? _FakeAdvanceOrchestrationAppService(),
      ),
      consumptionInstallmentAppServiceProvider.overrideWithValue(
        installmentService ?? _FakeConsumptionInstallmentAppService(),
      ),
      amortizationPlanAppServiceProvider.overrideWithValue(
        amortizationService ?? _FakeAmortizationPlanAppService(),
      ),
      advanceCaseRepositoryProvider.overrideWithValue(
        advanceCaseRepository ?? FakeAdvanceCaseRepository(),
      ),
      if (editAdvanceCase != null)
        advanceCaseForFormProvider(
          editAdvanceCase.id,
        ).overrideWith((ref) => editAdvanceCase),
      transactionQueryServiceProvider.overrideWithValue(
        transactionQueryService ?? _FakeTransactionQueryService(),
      ),
      transactionAccountOptionsProvider.overrideWithValue(
        AsyncData(
          TransactionAccountOptions(
            settlementAccounts: settlementAccounts,
            fundAccounts: fundAccounts,
            liabilityAccounts: liabilityAccounts,
            advanceReceivableAccounts: advanceReceivableAccounts,
            ordinaryReceivableAccounts: ordinaryReceivableAccounts,
            prepaidExpenseAccounts: prepaidExpenseAccounts,
            deferredIncomeAccounts: deferredIncomeAccounts,
            expenseSettlementAccounts: [
              ...settlementAccounts,
              ...accountsMatchingSelectionPurpose(
                ordinaryReceivableAccounts,
                AccountSelectionPurpose.expenseSettlement,
              ),
            ],
          ),
        ),
      ),
      categoryTreeProvider(
        AccountType.expense,
      ).overrideWithValue(AsyncData(expenseTree)),
      categoryTreeProvider(
        AccountType.income,
      ).overrideWithValue(AsyncData(incomeTree)),
      accountsByIdProvider.overrideWithValue(AsyncData(accountsById)),
      counterpartyListProvider.overrideWithValue(AsyncData(counterparties)),
      tagListProvider.overrideWithValue(const AsyncData(<TagView>[])),
      if (editTransactionId != null) ...[
        transactionDetailProvider(
          editTransactionId,
        ).overrideWithValue(AsyncValue.data(editDetail)),
        transactionTagIdsProvider(
          editTransactionId,
        ).overrideWithValue(const AsyncData(<String>{})),
      ],
      if (amortizationPlan != null) ...[
        amortizationPlanProvider(
          amortizationPlan.id,
        ).overrideWith((ref) => Stream.value(amortizationPlan)),
        if (amortizationInitialDetail != null) ...[
          transactionDetailProvider(
            amortizationPlan.initialTransactionId,
          ).overrideWithValue(AsyncData(amortizationInitialDetail)),
          transactionTagIdsProvider(
            amortizationPlan.initialTransactionId,
          ).overrideWithValue(AsyncData(amortizationInitialTagIds)),
        ],
      ],
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void _fillValidDailyExpense(TransactionFormViewModel viewModel) {
  viewModel
    ..setExpenseCategory(rootId: 'food', categoryId: 'lunch')
    ..setFromAccountId('cash');
}

Account _account(
  String id, {
  AccountType type = AccountType.asset,
  String? profileKey,
  Currency currency = Currency.cny,
}) {
  final profile = AccountProfileKind.fromKey(profileKey);
  return Account(
    id: id,
    name: id,
    type: type,
    subtype: profile?.accountSubtype,
    profileKey: profileKey,
    balance: Money.zero(currency),
  );
}

Account _receivableAccount(String id) {
  return Account(
    id: id,
    name: id,
    type: AccountType.asset,
    subtype: AccountSubtype.receivable,
    profileKey: AccountProfileKind.receivable.key,
    balance: const Money(minorUnits: 0, currency: Currency.cny),
  );
}

TransactionReadModel _transactionDetail({String? counterpartyId}) {
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: 'tx-1',
      businessPurpose: BusinessPurpose.dailyExpense,
      occurredAt: DateTime(2026, 1, 2, 8, 30),
      primaryAmount: const Money(minorUnits: 1234, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      counterpartyId: counterpartyId,
      note: 'note',
    ),
    createdAt: DateTime(2026, 1, 2, 8, 30),
    lines: const [
      TransactionLine(
        id: 'category',
        transactionId: 'tx-1',
        lineNo: 1,
        role: TransactionRole.category,
        accountId: 'food',
        amount: Money(minorUnits: 1234, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'settlement',
        transactionId: 'tx-1',
        lineNo: 2,
        role: TransactionRole.settlementOut,
        accountId: 'cash',
        amount: Money(minorUnits: 1234, currency: Currency.cny),
      ),
    ],
  );
}

TransactionReadModel _lendingTransactionDetail() {
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: 'lending-1',
      businessPurpose: BusinessPurpose.lending,
      occurredAt: DateTime(2026, 8, 21),
      primaryAmount: const Money(minorUnits: 5000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
    ),
    createdAt: DateTime(2026, 8, 21),
    lines: const [
      TransactionLine(
        id: 'receivable',
        transactionId: 'lending-1',
        lineNo: 1,
        role: TransactionRole.receivable,
        accountId: 'receivable',
        amount: Money(minorUnits: 5000, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'settlement',
        transactionId: 'lending-1',
        lineNo: 2,
        role: TransactionRole.settlementOut,
        accountId: 'cash',
        amount: Money(minorUnits: 5000, currency: Currency.cny),
      ),
    ],
  );
}

TransactionReadModel _aaAdvanceDetail() {
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: 'aa-1',
      businessPurpose: BusinessPurpose.advance,
      occurredAt: DateTime(2026, 1, 2, 8, 30),
      primaryAmount: const Money(minorUnits: 1000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      ownership: advanceOwnership(
        management: AdvanceTrackingMode.itemized,
        ownerId: 'aa-1',
        scenario: AdvanceScenario.aa,
      ),
    ),
    createdAt: DateTime(2026, 1, 2, 8, 30),
    lines: const [
      TransactionLine(
        id: 'category',
        transactionId: 'aa-1',
        lineNo: 1,
        role: TransactionRole.advanceExpenseCategory,
        accountId: 'food',
        amount: Money(minorUnits: 1000, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'self-borne',
        transactionId: 'aa-1',
        lineNo: 2,
        role: TransactionRole.advanceSelfBorne,
        accountId: 'food',
        amount: Money(minorUnits: 104, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'receivable',
        transactionId: 'aa-1',
        lineNo: 3,
        role: TransactionRole.receivable,
        accountId: 'company',
        amount: Money(minorUnits: 896, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'settlement',
        transactionId: 'aa-1',
        lineNo: 4,
        role: TransactionRole.settlementOut,
        accountId: 'cash',
        amount: Money(minorUnits: 1000, currency: Currency.cny),
      ),
    ],
  );
}

TransactionReadModel _transferTransactionDetail({
  List<TransactionLine>? overrideLines,
  Money? primaryAmount,
  Money? baseAmount,
  BookingRates? bookingRates,
}) {
  const amount = Money(minorUnits: 2000, currency: Currency.cny);
  const fee = Money(minorUnits: 300, currency: Currency.cny);
  const discount = Money(minorUnits: 200, currency: Currency.cny);
  final lines =
      overrideLines ??
      const [
        TransactionLine(
          id: 'transfer-out',
          transactionId: 'transfer-1',
          lineNo: 1,
          role: TransactionRole.settlementOut,
          accountId: 'cash',
          amount: amount,
        ),
        TransactionLine(
          id: 'transfer-in',
          transactionId: 'transfer-1',
          lineNo: 2,
          role: TransactionRole.settlementIn,
          accountId: 'bank',
          amount: amount,
        ),
        TransactionLine(
          id: 'transfer-fee',
          transactionId: 'transfer-1',
          lineNo: 3,
          role: TransactionRole.fee,
          amount: fee,
        ),
        TransactionLine(
          id: 'transfer-discount',
          transactionId: 'transfer-1',
          lineNo: 4,
          role: TransactionRole.discount,
          amount: discount,
        ),
      ];
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      id: 'transfer-1',
      businessPurpose: BusinessPurpose.transfer,
      occurredAt: DateTime(2026, 8, 22),
      primaryAmount: primaryAmount ?? amount,
      baseAmount: baseAmount,
      bookingRates: bookingRates ?? testBookingRates(),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      lines: lines,
    ),
    createdAt: DateTime(2026, 8, 22),
    lines: lines,
  );
}

class _FakeTransactionQueryService implements TransactionQueryService {
  _FakeTransactionQueryService([
    this._accountIdByCategory = const <String, String?>{},
  ]) : lookup = null;

  _FakeTransactionQueryService.withLookup(this.lookup)
    : _accountIdByCategory = const <String, String?>{};

  final Map<String, String?> _accountIdByCategory;
  final Future<String?> Function(String categoryId)? lookup;
  final categoryIds = <String>[];

  @override
  Future<String?> findLastUsedSettlementAccountId(String categoryId) async {
    categoryIds.add(categoryId);
    if (lookup case final lookup?) return lookup(categoryId);
    return _accountIdByCategory[categoryId];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeAdvanceOrchestrationAppService
    implements AdvanceOrchestrationAppService {
  _FakeAdvanceOrchestrationAppService({this.exception});

  final Object? exception;
  final createCommands = <CreateAdvanceWorkflowCommand>[];
  final createSceneCommands = <CreateExpenseSceneWorkflowCommand>[];
  final editCommands = <EditAdvanceWorkflowCommand>[];
  final expenseSceneCommands = <EditExpenseSceneWorkflowCommand>[];

  @override
  Future<String> createAdvance(CreateAdvanceWorkflowCommand command) async {
    createCommands.add(command);
    return 'advance-transaction';
  }

  @override
  Future<String> createExpenseScene(
    CreateExpenseSceneWorkflowCommand command,
  ) async {
    if (exception case final exception?) throw exception;
    createSceneCommands.add(command);
    return 'expense-transaction';
  }

  @override
  Future<String> editAdvance(EditAdvanceWorkflowCommand command) async {
    editCommands.add(command);
    return command.transactionId;
  }

  @override
  Future<String> editExpenseScene(
    EditExpenseSceneWorkflowCommand command,
  ) async {
    expenseSceneCommands.add(command);
    return command.transactionId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeConsumptionInstallmentAppService
    implements ConsumptionInstallmentAppService {
  final consumptionCommands = <CreateConsumptionInstallmentCommand>[];

  @override
  Future<ConsumptionInstallmentResult> create(
    CreateConsumptionInstallmentCommand command,
  ) async {
    consumptionCommands.add(command);
    return ConsumptionInstallmentResult(
      contractId: 'contract-${consumptionCommands.length}',
      purchaseTransactionId: 'purchase-${consumptionCommands.length}',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeAmortizationPlanAppService implements AmortizationPlanAppService {
  final commands = <CreateAmortizationPlanCommand>[];
  final updates = <UpdateAmortizationPlanCommand>[];

  @override
  Future<String> createPlan(CreateAmortizationPlanCommand command) async {
    commands.add(command);
    return 'plan-${commands.length}';
  }

  @override
  Future<void> updatePlan(UpdateAmortizationPlanCommand command) async {
    updates.add(command);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeTransactionPostingAppService
    implements
        TransactionPostingAppService,
        ReceivableTransactionPostingAppService {
  final incomeCommands = <CreateIncomeCommand>[];
  final transferCommands = <CreateTransferCommand>[];
  final borrowingCommands = <CreateBorrowingCommand>[];
  final lendingCommands = <CreateLendingCommand>[];

  @override
  Future<PostedTransactionResult> createExpense(
    CreateExpenseCommand command,
  ) async {
    return _postedResult();
  }

  @override
  Future<PostedTransactionResult> createIncome(
    CreateIncomeCommand command,
  ) async {
    incomeCommands.add(command);
    return _postedResult();
  }

  @override
  Future<PostedTransactionResult> createTransfer(
    CreateTransferCommand command,
  ) async {
    transferCommands.add(command);
    return _postedResult();
  }

  @override
  Future<PostedTransactionResult> createAdvance(
    CreateAdvanceCommand command,
  ) async {
    return _postedResult();
  }

  @override
  Future<PostedTransactionResult> createBorrowing(
    CreateBorrowingCommand command,
  ) async {
    borrowingCommands.add(command);
    return _postedResult();
  }

  @override
  Future<PostedTransactionResult> createLending(
    CreateLendingCommand command,
  ) async {
    lendingCommands.add(command);
    return _postedResult();
  }

  @override
  Future<PostedTransactionResult> createReceivableCollection(
    CreateReceivableCollectionCommand command,
  ) async => _postedResult();

  @override
  Future<PostedTransactionResult> createBadDebt(
    CreateBadDebtCommand command,
  ) async => _postedResult();

  @override
  Future<PostedTransactionResult> createDebtRelief(
    CreateDebtReliefCommand command,
  ) async => _postedResult();

  PostedTransactionResult _postedResult() {
    return const PostedTransactionResult(transactionId: 'transaction-1');
  }

  @override
  Future<PostedTransactionResult> adjustBalance(AdjustBalanceCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> adjustBalanceBy(
    AdjustBalanceByCommand command,
  ) => throw UnimplementedError();

  @override
  Future<PostedTransactionResult> settleAdvance(
    CreateAdvanceSettlementCommand command,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createOpeningBalance(
    CreateOpeningBalanceCommand command,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createRefund(CreateRefundCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createAdvanceCollection(
    CreateAdvanceCollectionCommand command,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createRepayment(
    CreateRepaymentCommand command,
  ) {
    throw UnimplementedError();
  }
}

class _FakeTransactionEditAppService
    implements TransactionEditAppService, ReceivableTransactionEditAppService {
  final transferCommands = <EditTransferCommand>[];
  final lendingCommands = <EditLendingCommand>[];
  final deletedTransactionIds = <String>[];

  @override
  Future<PostedTransactionResult> editExpense(
    EditExpenseCommand command,
  ) async {
    return const PostedTransactionResult(transactionId: 'transaction-1');
  }

  @override
  Future<PostedTransactionResult> editIncome(EditIncomeCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> editTransfer(
    EditTransferCommand command,
  ) async {
    transferCommands.add(command);
    return const PostedTransactionResult(transactionId: 'transfer-1');
  }

  @override
  Future<PostedTransactionResult> editAdvance(
    EditAdvanceCommand command,
  ) async {
    return const PostedTransactionResult(transactionId: 'transaction-1');
  }

  @override
  Future<PostedTransactionResult> editBorrowing(EditBorrowingCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> editLending(
    EditLendingCommand command,
  ) async {
    lendingCommands.add(command);
    return const PostedTransactionResult(transactionId: 'lending-1');
  }

  @override
  Future<void> deleteTransaction(DeleteTransactionCommand command) async {
    deletedTransactionIds.add(command.transactionId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<PostedTransactionResult> editRefund(EditRefundCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> editAdvanceSettlement(
    EditAdvanceSettlementCommand command,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> editAdvanceCollection(
    EditAdvanceCollectionCommand command,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> editRepayment(EditRepaymentCommand command) {
    throw UnimplementedError();
  }
}
