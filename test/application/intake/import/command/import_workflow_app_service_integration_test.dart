import '../../../../helper/booking_context_fixtures.dart';
import '../../../../helper/credit_ledger_account_lookup.dart';
import '../../../../helper/ledger_configuration_override.dart';
import '../../../../helper/book_selection_override.dart';
import '../../../../helper/fake_book_repository.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_credit_bill_source_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Value;
import 'package:logging/logging.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/intake/import/command/import_workflow_app_service.dart';
import 'package:smartflow/application/intake/import/import_workflow_models.dart';
import 'package:smartflow/application/credit/account/command/credit_account_app_service.dart';
import 'package:smartflow/application/ledger/account/command/account_app_service.dart';
import 'package:smartflow/application/ledger/account/query/account_query_service.dart';
import 'package:smartflow/application/ledger/category/command/category_app_service.dart';
import 'package:smartflow/application/ledger/transaction/command/transaction_edit_app_service.dart';
import 'package:smartflow/application/ledger/transaction/command/transaction_ledger_writer.dart';
import 'package:smartflow/application/ledger/transaction/command/transaction_posting_app_service.dart';
import 'package:smartflow/application/ledger/transaction/query/transaction_query_service.dart';
import 'package:smartflow/application/orchestration/advance/command/advance_orchestration_app_service.dart';
import 'package:rational/rational.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/domain/intake/import/import_error_code.dart';
import 'package:smartflow/domain/intake/import/import_models.dart';
import 'package:smartflow/domain/intake/rules/recognition_rule.dart';
import 'package:smartflow/domain/intake/rules/recognition_rule_catalog.dart';
import 'package:smartflow/domain/intake/rules/recognition_rule_configuration.dart';
import 'package:smartflow/domain/intake/import/import_persistence_models.dart';
import 'package:smartflow/domain/credit/valobj/credit_account_enums.dart';
import 'package:smartflow/domain/ledger/service/account/account_role_policy.dart';
import 'package:smartflow/domain/ledger/service/posting/account_posting_service.dart';
import 'package:smartflow/domain/ledger/service/posting/ledger_posting_service.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_engine.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/feature/import/view_model/import_view_model.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';
import 'package:smartflow/infrastructure/intake/import/ledger_import_port.dart';
import 'package:smartflow/infrastructure/credit/adapter/ledger_credit_account_port.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_bill_generation_suppression_repository.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_bill_repository.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_credit_account_repository.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_installment_repository.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_repayment_repository.dart';
import 'package:smartflow/infrastructure/intake/import/repository/drift_import_batch_repository.dart';
import 'package:smartflow/infrastructure/intake/import/repository/drift_import_mapping_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_account_query_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_account_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_entry_read_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_ledger_metrics_source.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_posting_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_system_account_resolver.dart';
import 'package:smartflow/infrastructure/orchestration/advance_ledger_port.dart';
import 'package:smartflow/infrastructure/orchestration/repository/drift_advance_case_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_transaction_line_read_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_transaction_read_repository.dart';

import '../../../../helper/sequential_id_generator.dart';
import '../../../../helper/test_app_database.dart';
import '../../../../helper/fake_counterparty_repository.dart';
import '../../../../helper/fake_transaction_tag_repository.dart';

void main() {
  test('does not invent a currency for an import account creation', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.database.close);
    const account = ImportSourceEntity(
      source: ImportSource.wechat,
      kind: ImportEntityKind.account,
      sourceEntityKey: 'account:unknown-currency',
      displayName: '币种未确定的来源账户',
      currency: null,
    );

    final review = await fixture.service.review(
      _singleExpensePlan(account: account),
    );

    expect(
      review.plannedCreations.containsKey(ImportMappingKey.fromEntity(account)),
      isFalse,
    );
    expect(review.groups.single.isBlocked, isTrue);
  });

  for (final repayment in [true, false]) {
    test(
      'imports USD ${repayment ? 'repayment' : 'receivable collection'} with omitted optional amounts',
      () async {
        final fixture = await _Fixture.create();
        addTearDown(fixture.database.close);
        for (final (id, type, profile) in [
          ('usd-cash', AccountType.asset, 'ledger.fund'),
          (
            'usd-debt',
            repayment ? AccountType.liability : AccountType.asset,
            repayment ? 'ledger.payable' : 'ledger.receivable',
          ),
        ]) {
          await _insertAccount(
            fixture.database,
            id,
            id,
            type,
            profileKey: profile,
            currencyCode: Currency.usd.code,
          );
        }
        final rates = BookingRates(Currency.cny, {
          Currency.usd: Rational.fromInt(7),
        });
        final principal = Money.parse('10', currency: Currency.usd);
        final occurredAt = DateTime(2026, 12, 7);
        final draft = repayment
            ? ImportRepaymentDraft(
                bookingRates: rates,
                principal: principal,
                liabilityAccount: _accountReference('usd-debt'),
                paidFrom: _accountReference('usd-cash'),
                occurredAt: occurredAt,
              )
            : ImportReceivableCollectionDraft(
                bookingRates: rates,
                principal: principal,
                receivableAccount: _accountReference('usd-debt'),
                receiveAccount: _accountReference('usd-cash'),
                occurredAt: occurredAt,
              );
        final entities = [
          for (final id in ['usd-cash', 'usd-debt'])
            ImportSourceEntity(
              source: ImportSource.yimu,
              kind: ImportEntityKind.account,
              sourceEntityKey: 'account:$id',
              displayName: id,
              currency: Currency.usd,
            ),
        ];
        final plan = ImportParseResult(
          source: ImportSource.yimu,
          sourceEntities: entities,
          groups: [
            ImportTransactionGroupDraft(
              topLevel: draft,
              sourceOperationFingerprint: 'usd-$repayment',
              fingerprintVersion: 1,
            ),
          ],
        );
        final review = await fixture.service.review(plan);
        expect(review.groups.single.isBlocked, isFalse);
        await fixture.service.commit(
          ImportCommitCommand(
            plan: plan,
            mappings: review.effectiveMappings,
            selectedGroupIndexes: const {0},
          ),
        );
        final transaction =
            (await fixture.database.select(fixture.database.transactions).get())
                .single;
        expect(transaction.currencyCode, Currency.usd.code);
        expect(transaction.primaryAmountMinor, 1000);
        expect(transaction.baseAmountMinor, 7000);
        final cash = await fixture.accounts.findById('usd-cash');
        expect(
          cash!.balance,
          Money.parse(repayment ? '-10' : '10', currency: Currency.usd),
        );
      },
    );
  }

  test(
    'imports explicit USD with its rate and blocks the same draft without it',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      await _insertAccount(
        fixture.database,
        'cash-usd',
        '美元账户',
        AccountType.asset,
        currencyCode: Currency.usd.code,
      );

      const sourceAccount = ImportSourceEntity(
        source: ImportSource.alipay,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:cash-usd',
        displayName: '美元账户',
        currency: Currency.usd,
      );
      const sourceCategory = ImportSourceEntity(
        source: ImportSource.alipay,
        kind: ImportEntityKind.category,
        sourceEntityKey: 'category:expense:food',
        displayName: '餐饮',
        categoryKind: ImportCategoryKind.expense,
        currency: Currency.cny,
      );
      const category = ImportCategoryReference(
        sourceEntityKey: 'category:expense:food',
        path: '餐饮',
        kind: ImportCategoryKind.expense,
      );
      final plan = ImportParseResult(
        source: ImportSource.alipay,
        sourceEntities: const [sourceAccount, sourceCategory],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportExpenseDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('10.00', currency: Currency.usd),
              paidFrom: const ImportAccountReference.source(
                sourceEntityKey: 'account:cash-usd',
                displayName: '美元账户',
              ),
              category: category,
              occurredAt: DateTime(2026, 4, 5),
            ),
            sourceOperationFingerprint: 'usd-expense',
            fingerprintVersion: 1,
          ),
        ],
      );
      await fixture.seedMapping(
        entity: sourceAccount,
        targetAccountId: 'cash-usd',
      );
      await fixture.seedMapping(
        entity: sourceCategory,
        targetAccountId: 'food',
      );

      final missingRateReview = await fixture.service.review(plan);
      expect(missingRateReview.groups.single.isBlocked, isTrue);
      expect(
        missingRateReview.groups.single.issues.any(
          (issue) => issue.message.contains('USD→CNY'),
        ),
        isTrue,
      );

      final rates = BookingRates(Currency.cny, {
        Currency.usd: Rational.fromInt(7),
      });
      final editedDraft = applyImportDraftEdit(
        plan.groups.single.topLevel,
        ImportDraftEdit(bookingRates: rates),
      );
      final pricedPlan = plan.copyWith(
        groups: [plan.groups.single.copyWith(topLevel: editedDraft)],
      );
      final pricedReview = await fixture.service.review(pricedPlan);
      expect(pricedReview.groups.single.isBlocked, isFalse);
      await fixture.service.commit(
        ImportCommitCommand(
          plan: pricedPlan,
          mappings: pricedReview.effectiveMappings,
          selectedGroupIndexes: const {0},
        ),
      );

      final transaction =
          (await fixture.database.select(fixture.database.transactions).get())
              .single;
      expect(transaction.currencyCode, Currency.usd.code);
      expect(transaction.primaryAmountMinor, 1000);
      expect(transaction.baseAmountMinor, 7000);
      final storedRate =
          (await fixture.database
                  .select(fixture.database.transactionBookingRates)
                  .get())
              .singleWhere((rate) => rate.currencyCode == Currency.usd.code);
      expect(storedRate.currencyCode, Currency.usd.code);
      expect(storedRate.rate, '7');
    },
  );

  test(
    'source account mappings precede shared exact-name, keyword and alias parsing',
    () async {
      final accountRule = RecognitionRule(
        id: 'card-rule',
        kind: RecognitionRuleKind.account,
        keywords: ['6620'],
        priority: 1,
        targetAccountId: 'cash',
      );
      var catalog = RecognitionRuleCatalog(rules: [accountRule]);
      final fixture = await _Fixture.create(loadRules: () async => catalog);
      addTearDown(fixture.database.close);
      await _insertAccount(
        fixture.database,
        'bank',
        '中国工商银行（6620）',
        AccountType.asset,
      );
      await _insertAccount(
        fixture.database,
        'stored',
        '已保存账户',
        AccountType.asset,
      );
      const exact = ImportSourceEntity(
        source: ImportSource.wechat,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:exact',
        displayName: '中国工商银行(6620)',
        currency: Currency.cny,
      );
      final exactPlan = _singleExpensePlan(account: exact);
      final exactKey = ImportMappingKey.fromEntity(exact);
      expect(
        (await fixture.service.review(exactPlan)).effectiveMappings[exactKey],
        'bank',
      );
      await fixture.seedMapping(entity: exact, targetAccountId: 'stored');
      expect(
        (await fixture.service.review(exactPlan)).effectiveMappings[exactKey],
        'stored',
      );
      expect(
        (await fixture.service.review(
          exactPlan,
          temporaryMappings: {exactKey: 'cash'},
        )).effectiveMappings[exactKey],
        'cash',
      );

      final card = exact.copyWith(
        sourceEntityKey: 'account:card',
        displayName: '工商银行储蓄卡(6620)',
      );
      final cardPlan = _singleExpensePlan(account: card);
      final cardKey = ImportMappingKey.fromEntity(card);
      expect(
        (await fixture.service.review(cardPlan)).effectiveMappings[cardKey],
        'cash',
      );
      catalog = RecognitionRuleCatalog(
        rules: [accountRule.copyWith(enabled: false)],
      );
      expect(
        (await fixture.service.review(cardPlan)).effectiveMappings[cardKey],
        'bank',
      );

      final unknown = exact.copyWith(
        sourceEntityKey: 'account:unknown',
        displayName: '陌生银行储蓄卡(9001)',
      );
      final unknownKey = ImportMappingKey.fromEntity(unknown);
      final review = await fixture.service.review(
        _singleExpensePlan(account: unknown),
      );
      expect(review.effectiveMappings.containsKey(unknownKey), isFalse);
      expect(review.plannedCreations[unknownKey]!.name, unknown.displayName);
      expect(
        review.plannedCreations[unknownKey]!.descriptor,
        ImportTargetDescriptor.fundAccount,
      );
    },
  );

  test(
    'inferred categories ignore source mappings and corrections stay in the current import',
    () async {
      final fixture = await _Fixture.create(
        loadRules: () async => RecognitionRuleCatalog(
          rules: [
            RecognitionRule(
              id: 'coffee',
              kind: RecognitionRuleKind.category,
              keywords: ['咖啡'],
              priority: 1,
              targetAccountId: 'food',
              targetCategoryKind: ImportCategoryKind.expense,
            ),
          ],
        ),
      );
      addTearDown(fixture.database.close);
      await _insertAccount(
        fixture.database,
        'legacy-category',
        '旧映射分类',
        AccountType.expense,
      );
      await _insertAccount(
        fixture.database,
        'manual-category',
        '本次分类',
        AccountType.expense,
      );
      const category = ImportCategoryReference.inferred(
        candidateKey: 'candidate:expense:1',
        matchingText: '瑞幸咖啡\n拿铁',
        kind: ImportCategoryKind.expense,
      );
      final plan = _singleExpensePlan(category: category);
      final key = ImportMappingKey.fromCategory(plan.source, category);
      // Legacy or coincident source keys must not address a per-record candidate.
      await fixture.seedMapping(
        entity: ImportSourceEntity(
          source: plan.source,
          kind: ImportEntityKind.category,
          sourceEntityKey: category.referenceKey,
          displayName: '旧来源分类',
          categoryKind: ImportCategoryKind.expense,
          currency: Currency.cny,
        ),
        targetAccountId: 'legacy-category',
      );
      final review = await fixture.service.review(plan);
      expect(plan.sourceCategories, isEmpty);
      expect(review.effectiveMappings[key], 'food');
      expect(review.plannedCreations.containsKey(key), isFalse);
      final manual = await fixture.service.review(
        plan,
        temporaryMappings: {key: 'manual-category'},
      );
      expect(manual.effectiveMappings[key], 'manual-category');
      await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: manual.effectiveMappings,
          selectedGroupIndexes: {0},
          saveMappingConfiguration: true,
        ),
      );
      final stored = await fixture.mappings.findBySource(plan.source);
      expect(
        stored
            .where((mapping) => mapping.entityKind == ImportEntityKind.category)
            .single
            .targetAccountId,
        'legacy-category',
      );
      expect(
        stored
            .where((mapping) => mapping.entityKind == ImportEntityKind.account)
            .single
            .targetAccountId,
        'cash',
      );
      expect(
        (await fixture.service.review(plan)).effectiveMappings[key],
        'food',
      );
      expect(
        manual.plan.groups.single.sourceOperationFingerprint,
        plan.groups.single.sourceOperationFingerprint,
      );
    },
  );

  test(
    'unavailable inferred targets require selection and never generate category creation',
    () async {
      final fixture = await _Fixture.create(
        loadRules: () async => RecognitionRuleCatalog(
          rules: [
            RecognitionRule(
              id: 'deleted',
              kind: RecognitionRuleKind.category,
              keywords: ['咖啡'],
              priority: 1,
              targetAccountId: 'deleted-category',
              targetCategoryKind: ImportCategoryKind.expense,
            ),
          ],
        ),
      );
      addTearDown(fixture.database.close);
      const category = ImportCategoryReference.inferred(
        candidateKey: 'candidate:expense:1',
        matchingText: '咖啡',
        kind: ImportCategoryKind.expense,
      );
      final plan = _singleExpensePlan(category: category);
      final key = ImportMappingKey.fromCategory(plan.source, category);
      final review = await fixture.service.review(plan);
      expect(review.effectiveMappings.containsKey(key), isFalse);
      expect(review.plannedCreations.containsKey(key), isFalse);
      expect(review.groups.single.isBlocked, isTrue);
      expect(
        review.mappingItems
            .firstWhere((item) => item.key == key)
            .creationOptions,
        isEmpty,
      );
      final manual = await fixture.service.review(
        plan,
        temporaryMappings: {key: 'food'},
      );
      expect(manual.groups.single.isBlocked, isFalse);
    },
  );

  test(
    'explicit source categories use source mapping and exact matching instead of commodity rules',
    () async {
      final fixture = await _Fixture.create(
        loadRules: () async => RecognitionRuleCatalog(
          rules: [
            RecognitionRule(
              id: 'coffee',
              kind: RecognitionRuleKind.category,
              keywords: ['咖啡'],
              priority: 1,
              targetAccountId: 'food',
              targetCategoryKind: ImportCategoryKind.expense,
            ),
          ],
        ),
      );
      addTearDown(fixture.database.close);
      const category = ImportCategoryReference(
        sourceEntityKey: 'category:expense:新分类',
        path: '新分类',
        kind: ImportCategoryKind.expense,
      );
      final plan = _singleExpensePlan(category: category, note: '咖啡');
      final key = ImportMappingKey.fromCategory(plan.source, category);
      final review = await fixture.service.review(plan);
      expect(review.effectiveMappings.containsKey(key), isFalse);
      expect(review.plannedCreations[key]!.name, '新分类');
      await fixture.seedMapping(
        entity: plan.sourceCategories.single,
        targetAccountId: 'food',
      );
      final mapped = await fixture.service.review(plan);
      expect(mapped.effectiveMappings[key], 'food');
      expect(mapped.plannedCreations.containsKey(key), isFalse);
    },
  );

  test(
    'missing bill categories fall back to existing other and manual changes are session-only',
    () async {
      final catalog =
          RecognitionRuleCatalog(
            rules: const [],
            fallbackPaths: {
              ImportCategoryKind.expense: ['其他'],
            },
          ).withConfiguration(
            RecognitionRuleConfiguration(
              targetBindings: {
                RecognitionRuleCatalog.fallbackRuleId(
                  ImportCategoryKind.expense,
                ): 'expense-other',
              },
            ),
          );
      final fixture = await _Fixture.create(loadRules: () async => catalog);
      addTearDown(fixture.database.close);
      await _insertAccount(
        fixture.database,
        'expense-other',
        '其他',
        AccountType.expense,
      );
      const category = ImportCategoryReference.inferred(
        candidateKey: 'candidate:expense:1',
        matchingText: '未知商品',
        kind: ImportCategoryKind.expense,
      );
      final plan = _singleExpensePlan(category: category);
      final key = ImportMappingKey.fromCategory(plan.source, category);
      final review = await fixture.service.review(plan);
      expect(review.effectiveMappings[key], 'expense-other');
      expect(review.groups.single.hasWarnings, isTrue);
      expect(
        review.groups.single.issues.map((issue) => issue.code),
        contains('category_fallback'),
      );
      expect(review.plannedCreations.containsKey(key), isFalse);
      final manual = await fixture.service.review(
        plan,
        temporaryMappings: {key: 'food'},
      );
      expect(manual.groups.single.hasWarnings, isFalse);
      await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: manual.effectiveMappings,
          selectedGroupIndexes: {0},
          saveMappingConfiguration: true,
        ),
      );
      expect(
        (await fixture.mappings.findBySource(
          plan.source,
        )).where((mapping) => mapping.entityKind == ImportEntityKind.category),
        isEmpty,
      );
    },
  );

  for (final reverting in [false, true]) {
    test(
      '${reverting ? 'revert' : 'commit'} logs each SQLite write failure once at the action boundary',
      () async {
        final fixture = await _Fixture.create();
        addTearDown(fixture.database.close);
        final plan = _expenseRefundAndNoAccountIncomePlan();
        await fixture.saveMappings(plan.sourceEntities);
        final review = await fixture.service.review(plan);
        String? batchId;
        if (reverting) {
          final result = await fixture.service.commit(
            ImportCommitCommand(
              plan: plan,
              mappings: review.effectiveMappings,
              selectedGroupIndexes: {0, 1},
            ),
          );
          batchId = result.batch!.id;
        }
        final viewModel = _preparedViewModel(fixture, review);
        final records = <LogRecord>[];
        final subscription = Logger.root.onRecord.listen((record) {
          if (record.error != null) records.add(record);
        });
        addTearDown(subscription.cancel);

        await fixture.database.customStatement('PRAGMA query_only = ON');
        for (var attempt = 1; attempt <= 2; attempt++) {
          if (reverting) {
            expect(
              await viewModel.revertBatch(batchId!),
              isA<ImportActionFailure<ImportBatch>>(),
            );
          } else {
            expect(
              await viewModel.commitSelectedGroups(),
              isA<ImportActionFailure<ImportCommitResult>>(),
            );
          }
          // The real SQLite failure must retain its cause and original stack.
          expect(records.last.error, isA<Exception>());
          expect(records.last.error.toString(), contains('readonly database'));
          expect(records.last.stackTrace, isNotNull);
          expect(records, hasLength(attempt));
          expect(records.last.level, Level.SEVERE);
          expect(records.last.loggerName, 'feature.import');
          if (reverting) expect(records.last.message, contains(batchId!));
          expect(
            records.last.message,
            contains(
              reverting
                  ? ImportErrorCode.revertFailed.code
                  : ImportErrorCode.commitFailed.code,
            ),
          );
        }
      },
    );
  }

  test(
    'creates a credit account with centralized import cycle defaults',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      const creditEntity = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:来源信用卡',
        displayName: '来源信用卡',
        allowedTargetDescriptors: {ImportTargetDescriptor.creditAccount},
        preferredTargetDescriptor: ImportTargetDescriptor.creditAccount,
        currency: Currency.cny,
      );
      final plan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [creditEntity],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportOpeningBalanceDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('500', currency: Currency.cny),
              account: const ImportAccountReference.source(
                sourceEntityKey: 'account:来源信用卡',
                displayName: '来源信用卡',
              ),
              occurredAt: DateTime(2026, 4, 6),
            ),
            sourceOperationFingerprint: 'credit-account-fingerprint',
            fingerprintVersion: 1,
          ),
        ],
      );
      final review = await fixture.service.review(plan);

      await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: review.effectiveMappings,
          plannedCreations: review.plannedCreations,
          selectedGroupIndexes: const {0},
        ),
      );

      final account =
          (await fixture.database.select(fixture.database.accounts).get())
              .singleWhere((row) => row.name == '来源信用卡');
      expect(account.accountProfileKey, 'credit.credit');
      final extension =
          (await fixture.database
                  .select(fixture.database.creditLiabilityAccounts)
                  .get())
              .singleWhere((row) => row.accountId == account.id);
      expect(extension.kind, CreditLiabilityAccountKind.credit);
      expect(extension.billingDay, 1);
      expect(extension.repaymentDay, 15);
      expect(extension.billingDayToNext, isTrue);
    },
  );

  test(
    'creates a debt-source liability as a loan account with credit extension',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      const loanEntity = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:来源贷款',
        displayName: '来源贷款',
        allowedTargetDescriptors: {ImportTargetDescriptor.loanAccount},
        preferredTargetDescriptor: ImportTargetDescriptor.loanAccount,
        currency: Currency.cny,
      );
      final plan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [loanEntity],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportOpeningBalanceDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('1000', currency: Currency.cny),
              account: const ImportAccountReference.source(
                sourceEntityKey: 'account:来源贷款',
                displayName: '来源贷款',
              ),
              occurredAt: DateTime(2026, 4, 6),
            ),
            sourceOperationFingerprint: 'loan-account-fingerprint',
            fingerprintVersion: 1,
          ),
        ],
      );
      final review = await fixture.service.review(plan);
      final creation = review.plannedCreations.values.single;
      expect(creation.descriptor, ImportTargetDescriptor.loanAccount);
      final mappingItem = review.mappingItems.single;
      expect(mappingItem.sourceDescription, '账户');
      expect(mappingItem.action, ImportMappingAction.create);
      expect(mappingItem.targetDescription, '贷款账户');
      expect(mappingItem.creationOptions.map((option) => option.descriptor), [
        ImportTargetDescriptor.loanAccount,
      ]);
      expect(
        mappingItem.existingTargetOptions,
        everyElement(
          isA<ImportMappingTarget>().having(
            (target) => target.descriptor,
            'descriptor',
            ImportTargetDescriptor.loanAccount,
          ),
        ),
      );

      final result = await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: review.effectiveMappings,
          plannedCreations: review.plannedCreations,
          selectedGroupIndexes: const {0},
        ),
      );
      expect(result.createdBatch, isTrue);
      final account =
          (await fixture.database.select(fixture.database.accounts).get())
              .singleWhere((row) => row.name == '来源贷款');
      expect(account.accountProfileKey, 'credit.loan');
      final extensions = await fixture.database
          .select(fixture.database.creditLiabilityAccounts)
          .get();
      final extension = extensions.singleWhere(
        (row) => row.accountId == account.id,
      );
      expect(extension.kind, CreditLiabilityAccountKind.loan);
      expect(extension.billingDay, isNull);
      expect(extension.repaymentDay, isNull);
    },
  );

  test(
    'creates missing category parents once and maps the leaf category',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      const account = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:cash',
        displayName: '现金',
        currency: Currency.cny,
      );
      const category = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.category,
        sourceEntityKey: 'category:expense:临时食品 / 临时午餐',
        displayName: '临时食品 / 临时午餐',
        categoryKind: ImportCategoryKind.expense,
        currency: Currency.cny,
      );
      final plan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [account, category],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportExpenseDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('12', currency: Currency.cny),
              paidFrom: const ImportAccountReference.source(
                sourceEntityKey: 'account:cash',
                displayName: '现金',
              ),
              category: const ImportCategoryReference(
                sourceEntityKey: 'category:expense:临时食品 / 临时午餐',
                path: '临时食品 / 临时午餐',
                kind: ImportCategoryKind.expense,
              ),
              occurredAt: DateTime(2026, 4, 6),
            ),
            sourceOperationFingerprint: 'category-path-fingerprint',
            fingerprintVersion: 1,
          ),
        ],
      );

      final review = await fixture.service.review(plan);
      final result = await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: review.effectiveMappings,
          plannedCreations: review.plannedCreations,
          selectedGroupIndexes: const {0},
        ),
      );

      expect(result.createdBatch, isTrue);
      final rows = await fixture.database
          .select(fixture.database.accounts)
          .get();
      final parent = rows.singleWhere((row) => row.name == '临时食品');
      final leaf = rows.singleWhere((row) => row.name == '临时午餐');
      expect(leaf.parentId, parent.id);
      expect(leaf.accountType, AccountType.expense);
    },
  );

  test(
    'creates unmatched mapping targets only when the import is committed',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      const accountEntity = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:new-wallet',
        displayName: '新钱包',
        currency: Currency.cny,
      );
      const categoryEntity = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.category,
        sourceEntityKey: 'category:expense:new-food',
        displayName: '新餐饮',
        categoryKind: ImportCategoryKind.expense,
        currency: Currency.cny,
      );
      final plan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [accountEntity, categoryEntity],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportExpenseDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('25.00', currency: Currency.cny),
              paidFrom: const ImportAccountReference.source(
                sourceEntityKey: 'account:new-wallet',
                displayName: '新钱包',
              ),
              category: const ImportCategoryReference(
                sourceEntityKey: 'category:expense:new-food',
                path: '新餐饮',
                kind: ImportCategoryKind.expense,
              ),
              occurredAt: DateTime(2026, 4, 6),
            ),
            sourceOperationFingerprint: 'new-targets-fingerprint',
            fingerprintVersion: 1,
          ),
        ],
      );
      const accountKey = ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.account,
        sourceEntityKey: 'account:new-wallet',
      );
      const categoryKey = ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.category,
        sourceEntityKey: 'category:expense:new-food',
      );
      final creations = {
        accountKey: const ImportMappingCreation(
          name: '新钱包',
          descriptor: ImportTargetDescriptor.fundAccount,
          currency: Currency.cny,
        ),
        categoryKey: const ImportMappingCreation(
          name: '新餐饮',
          descriptor: ImportTargetDescriptor.expenseCategory,
          currency: Currency.cny,
        ),
      };

      final review = await fixture.service.review(
        plan,
        plannedCreations: creations,
      );

      expect(review.groups.single.canSelect, isTrue);
      expect(
        (await fixture.database.select(fixture.database.accounts).get()).where(
          (row) => row.name == '新钱包' || row.name == '新餐饮',
        ),
        isEmpty,
      );

      final result = await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: review.effectiveMappings,
          plannedCreations: creations,
          selectedGroupIndexes: const {0},
          saveMappingConfiguration: true,
        ),
      );

      expect(result.batch?.importedGroupCount, 1);
      expect(result.createdMappings.keys, containsAll(creations.keys));
      final createdTargets =
          (await fixture.database.select(fixture.database.accounts).get())
              .where((row) => row.name == '新钱包' || row.name == '新餐饮')
              .toList();
      expect(createdTargets, hasLength(2));
      final refreshed = await fixture.service.review(plan);
      expect(refreshed.defaultMappings.keys, containsAll(creations.keys));
      expect(refreshed.groups.single.canSelect, isTrue);
    },
  );

  test(
    'creates only the mapping kind used by selected transaction groups',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      const sharedSourceKey = 'shared-source-key';
      const accountKey = ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.account,
        sourceEntityKey: sharedSourceKey,
      );
      const categoryKey = ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.category,
        sourceEntityKey: sharedSourceKey,
      );
      final plan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [
          ImportSourceEntity(
            source: ImportSource.yimu,
            kind: ImportEntityKind.account,
            sourceEntityKey: sharedSourceKey,
            displayName: '新结算账户',
            currency: Currency.cny,
          ),
          ImportSourceEntity(
            source: ImportSource.yimu,
            kind: ImportEntityKind.category,
            sourceEntityKey: sharedSourceKey,
            displayName: '未使用分类',
            categoryKind: ImportCategoryKind.expense,
            currency: Currency.cny,
          ),
        ],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportInterestExpenseDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('2.00', currency: Currency.cny),
              paidFrom: const ImportAccountReference.source(
                sourceEntityKey: sharedSourceKey,
                displayName: '新结算账户',
              ),
              occurredAt: DateTime(2026, 4, 6),
            ),
            sourceOperationFingerprint: 'shared-source-key-fingerprint',
            fingerprintVersion: 1,
          ),
        ],
      );
      final creations = {
        accountKey: const ImportMappingCreation(
          name: '新结算账户',
          descriptor: ImportTargetDescriptor.fundAccount,
          currency: Currency.cny,
        ),
        categoryKey: const ImportMappingCreation(
          name: '未使用分类',
          descriptor: ImportTargetDescriptor.expenseCategory,
          currency: Currency.cny,
        ),
      };
      final review = await fixture.service.review(
        plan,
        plannedCreations: creations,
      );

      final result = await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: review.effectiveMappings,
          plannedCreations: creations,
          selectedGroupIndexes: const {0},
        ),
      );

      expect(result.createdMappings, contains(accountKey));
      expect(result.createdMappings, isNot(contains(categoryKey)));
      final accounts = await fixture.database
          .select(fixture.database.accounts)
          .get();
      expect(accounts.where((row) => row.name == '新结算账户'), hasLength(1));
      expect(accounts.where((row) => row.name == '未使用分类'), isEmpty);
    },
  );

  test(
    'reuses an existing-target mapping in the next import when saved',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      const account = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:import-wallet',
        displayName: '导入钱包',
        currency: Currency.cny,
      );
      const category = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.category,
        sourceEntityKey: 'category:expense:导入餐饮',
        displayName: '导入餐饮',
        categoryKind: ImportCategoryKind.expense,
        currency: Currency.cny,
      );
      const accountKey = ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.account,
        sourceEntityKey: 'account:import-wallet',
      );
      const categoryKey = ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.category,
        sourceEntityKey: 'category:expense:导入餐饮',
      );
      final firstPlan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [account, category],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportExpenseDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('18.00', currency: Currency.cny),
              paidFrom: const ImportAccountReference.source(
                sourceEntityKey: 'account:import-wallet',
                displayName: '导入钱包',
              ),
              category: const ImportCategoryReference(
                sourceEntityKey: 'category:expense:导入餐饮',
                path: '导入餐饮',
                kind: ImportCategoryKind.expense,
              ),
              occurredAt: DateTime(2026, 4, 6),
            ),
            sourceOperationFingerprint: 'saved-mapping-first',
            fingerprintVersion: 1,
          ),
        ],
      );
      final firstReview = await fixture.service.review(firstPlan);
      expect(
        firstReview.plannedCreations.keys,
        containsAll([accountKey, categoryKey]),
      );

      final selectedMappings = {accountKey: 'cash', categoryKey: 'food'};
      final result = await fixture.service.commit(
        ImportCommitCommand(
          plan: firstPlan,
          mappings: selectedMappings,
          selectedGroupIndexes: const {0},
          saveMappingConfiguration: true,
        ),
      );

      expect(result.createdBatch, isTrue);
      final secondPlan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [account, category],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportExpenseDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('20.00', currency: Currency.cny),
              paidFrom: const ImportAccountReference.source(
                sourceEntityKey: 'account:import-wallet',
                displayName: '导入钱包',
              ),
              category: const ImportCategoryReference(
                sourceEntityKey: 'category:expense:导入餐饮',
                path: '导入餐饮',
                kind: ImportCategoryKind.expense,
              ),
              occurredAt: DateTime(2026, 4, 7),
            ),
            sourceOperationFingerprint: 'saved-mapping-second',
            fingerprintVersion: 1,
          ),
        ],
      );
      final secondReview = await fixture.service.review(secondPlan);

      expect(secondReview.defaultMappings[accountKey], 'cash');
      expect(secondReview.defaultMappings[categoryKey], 'food');
      expect(secondReview.effectiveMappings[accountKey], 'cash');
      expect(secondReview.effectiveMappings[categoryKey], 'food');
      expect(secondReview.plannedCreations, isEmpty);
    },
  );

  test('maps a missing settlement account to the ghost account', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.database.close);
    const missingKey = 'review:missing:account:bill:2:account';
    const category = ImportSourceEntity(
      source: ImportSource.yimu,
      kind: ImportEntityKind.category,
      sourceEntityKey: 'category:expense:餐饮 / 生鲜',
      displayName: '餐饮 / 生鲜',
      categoryKind: ImportCategoryKind.expense,
      currency: Currency.cny,
    );
    const missing = ImportSourceEntity(
      source: ImportSource.yimu,
      kind: ImportEntityKind.account,
      sourceEntityKey: missingKey,
      displayName: '缺失账户（账单文件第 2 行）',
      isReviewPlaceholder: true,
      currency: Currency.cny,
    );
    final plan = ImportParseResult(
      source: ImportSource.yimu,
      sourceEntities: const [missing, category],
      groups: [
        ImportTransactionGroupDraft(
          topLevel: ImportExpenseDraft(
            bookingRates: testBookingRates(),
            amount: Money.parse('12.00', currency: Currency.cny),
            paidFrom: const ImportAccountReference.unresolved(
              sourceEntityKey: missingKey,
              displayName: '缺失账户（账单文件第 2 行）',
            ),
            category: const ImportCategoryReference(
              sourceEntityKey: 'category:expense:餐饮 / 生鲜',
              path: '餐饮 / 生鲜',
              kind: ImportCategoryKind.expense,
            ),
            occurredAt: DateTime(2026, 4, 6),
          ),
          sourceOperationFingerprint: 'missing-settlement-fingerprint',
          fingerprintVersion: 1,
          issues: const [
            ImportIssue(
              code: 'account_missing',
              message: '账户为空或未提供。',
              severity: ImportIssueSeverity.blocking,
            ),
          ],
        ),
      ],
    );
    await fixture.seedMapping(entity: category, targetAccountId: 'food');

    final review = await fixture.service.review(plan);

    const key = ImportMappingKey(
      source: ImportSource.yimu,
      entityKind: ImportEntityKind.account,
      sourceEntityKey: missingKey,
    );
    final target = review.targets.singleWhere(
      (candidate) => candidate.id == review.effectiveMappings[key],
    );
    expect(target.descriptor, ImportTargetDescriptor.ghostAccount);
    expect(review.groups.single.canSelect, isTrue);
    expect(review.defaultMappings, isNot(contains(key)));
  });

  test(
    'rejects a regular source account mapped to the ghost account',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      const account = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:regular',
        displayName: '普通账户',
        currency: Currency.cny,
      );
      const category = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.category,
        sourceEntityKey: 'category:expense:餐饮 / 生鲜',
        displayName: '餐饮 / 生鲜',
        categoryKind: ImportCategoryKind.expense,
        currency: Currency.cny,
      );
      final plan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [account, category],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportExpenseDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('12.00', currency: Currency.cny),
              paidFrom: const ImportAccountReference.source(
                sourceEntityKey: 'account:regular',
                displayName: '普通账户',
              ),
              category: const ImportCategoryReference(
                sourceEntityKey: 'category:expense:餐饮 / 生鲜',
                path: '餐饮 / 生鲜',
                kind: ImportCategoryKind.expense,
              ),
              occurredAt: DateTime(2026, 4, 6),
            ),
            sourceOperationFingerprint: 'regular-ghost-fingerprint',
            fingerprintVersion: 1,
          ),
        ],
      );
      final ghost =
          (await fixture.database.select(fixture.database.accounts).get())
              .singleWhere((row) => row.systemKey == SystemKey.ghostAccount);
      final mappings = {
        ImportMappingKey.fromEntity(account): ghost.id,
        ImportMappingKey.fromEntity(category): 'food',
      };

      await expectLater(
        fixture.service.commit(
          ImportCommitCommand(
            plan: plan,
            mappings: mappings,
            selectedGroupIndexes: const {0},
          ),
        ),
        throwsA(
          isA<ImportWorkflowException>().having(
            (error) => error.code,
            'code',
            ImportErrorCode.mappingTargetRoleInvalid.code,
          ),
        ),
      );
      expect(
        await fixture.database.select(fixture.database.transactions).get(),
        isEmpty,
      );
    },
  );

  test('keeps a non-settlement missing account blocked', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.database.close);
    const missingKey = 'review:missing:account:debt:2:liability';
    const missing = ImportSourceEntity(
      source: ImportSource.yimu,
      kind: ImportEntityKind.account,
      sourceEntityKey: missingKey,
      displayName: '缺失债务账户（债务文件第 2 行）',
      isReviewPlaceholder: true,
      currency: Currency.cny,
    );
    final plan = ImportParseResult(
      source: ImportSource.yimu,
      sourceEntities: const [missing],
      groups: [
        ImportTransactionGroupDraft(
          topLevel: ImportOpeningBalanceDraft(
            bookingRates: testBookingRates(),
            amount: Money.parse('100.00', currency: Currency.cny),
            account: const ImportAccountReference.unresolved(
              sourceEntityKey: missingKey,
              displayName: '缺失债务账户（债务文件第 2 行）',
            ),
            occurredAt: DateTime(2026, 4, 6),
          ),
          sourceOperationFingerprint: 'missing-liability-fingerprint',
          fingerprintVersion: 1,
          issues: const [
            ImportIssue(
              code: 'account_missing',
              message: '债务账户为空或未提供。',
              severity: ImportIssueSeverity.blocking,
            ),
          ],
        ),
      ],
    );

    final review = await fixture.service.review(plan);
    final key = ImportMappingKey.fromEntity(missing);

    expect(review.effectiveMappings, isNot(contains(key)));
    expect(review.plannedCreations, isNot(contains(key)));
    expect(review.groups.single.isBlocked, isTrue);
    expect(review.groups.single.canSelect, isFalse);
  });

  test(
    'commits groups atomically, records duplicates, and reverts idempotently',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      final plan = _expenseRefundAndNoAccountIncomePlan();
      await fixture.saveMappings(plan.sourceEntities);

      final review = await fixture.service.review(plan);
      expect(review.defaultMappings, hasLength(3));
      expect(review.groups.every((group) => group.canSelect), isTrue);

      final result = await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: review.effectiveMappings,
          selectedGroupIndexes: {0, 1},
          importedAt: DateTime(2026, 4, 7),
        ),
      );
      expect(result.batch?.importedGroupCount, 2);
      expect(result.batch?.createdTransactionCount, 3);
      expect(result.batch?.skippedGroupCount, 0);

      final rows = await fixture.database
          .select(fixture.database.transactions)
          .get();
      expect(rows, hasLength(3));
      expect(rows.every((row) => row.sourceKind == SourceKind.import), isTrue);
      final expense = rows.singleWhere(
        (row) => row.businessPurpose == BusinessPurpose.dailyExpense,
      );
      expect(expense.occurredAt, DateTime(2026, 4, 4, 12, 55));
      expect(expense.postedAt, DateTime(2026, 4, 5));
      expect(
        rows
            .singleWhere((row) => row.businessPurpose == BusinessPurpose.refund)
            .parentTransactionId,
        expense.id,
      );
      expect(
        rows
            .singleWhere(
              (row) => row.businessPurpose == BusinessPurpose.dailyIncome,
            )
            .isExcludedFromBudget,
        isTrue,
      );

      final duplicateResult = await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: review.effectiveMappings,
          selectedGroupIndexes: {0, 1},
        ),
      );
      expect(duplicateResult.batch, isNull);
      expect(duplicateResult.skippedGroupCount, 2);
      expect(await fixture.service.listBatches(), hasLength(1));

      final batchId = result.batch!.id;
      final reverted = await fixture.service.revertBatch(
        batchId,
        revertedAt: DateTime(2026, 4, 8),
      );
      expect(reverted.status, ImportBatchStatus.reverted);
      expect(
        await fixture.database.select(fixture.database.transactions).get(),
        isEmpty,
      );
      expect(
        (await fixture.accounts.findById('cash'))?.balance,
        Money.zero(Currency.cny),
      );

      final repeated = await fixture.service.revertBatch(batchId);
      expect(repeated.status, ImportBatchStatus.reverted);
      expect(repeated.revertedAt, DateTime(2026, 4, 8));
      expect(await fixture.service.findBatchItems(batchId), hasLength(2));
    },
  );

  test(
    'commits a confirmed exact duplicate when explicitly confirmed',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      final plan = _expenseRefundAndNoAccountIncomePlan();
      await fixture.saveMappings(plan.sourceEntities);

      final review = await fixture.service.review(plan);
      final first = await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: review.effectiveMappings,
          selectedGroupIndexes: {0},
          importedAt: DateTime(2026, 4, 7),
        ),
      );
      expect(first.batch?.importedGroupCount, 1);

      final reReviewed = await fixture.service.review(plan);
      expect(reReviewed.groups.first.isExactDuplicate, isTrue);

      final forced = await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: reReviewed.effectiveMappings,
          selectedGroupIndexes: {0},
          confirmedExactDuplicateIndexes: const {0},
          importedAt: DateTime(2026, 4, 9),
        ),
      );
      expect(forced.batch, isNotNull);
      expect(forced.batch?.importedGroupCount, 1);
      expect(forced.batch?.skippedGroupCount, 1);
      expect(
        await fixture.database.select(fixture.database.transactions).get(),
        hasLength(4),
      );
    },
  );

  test(
    'commits a transfer fee as an extra expense from the source account',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      await _insertAccount(fixture.database, 'bank', '银行卡', AccountType.asset);
      const fromEntity = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:cash',
        displayName: '现金',
        allowedTargetDescriptors: {ImportTargetDescriptor.fundAccount},
        preferredTargetDescriptor: ImportTargetDescriptor.fundAccount,
        currency: Currency.cny,
      );
      const toEntity = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:bank',
        displayName: '银行卡',
        allowedTargetDescriptors: {ImportTargetDescriptor.fundAccount},
        preferredTargetDescriptor: ImportTargetDescriptor.fundAccount,
        currency: Currency.cny,
      );
      final plan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [fromEntity, toEntity],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportTransferDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('27.00', currency: Currency.cny),
              feeAmount: Money.parse('3.00', currency: Currency.cny),
              fromAccount: const ImportAccountReference.source(
                sourceEntityKey: 'account:cash',
                displayName: '现金',
              ),
              toAccount: const ImportAccountReference.source(
                sourceEntityKey: 'account:bank',
                displayName: '银行卡',
              ),
              occurredAt: DateTime(2026, 8, 21, 20, 17),
            ),
            sourceOperationFingerprint: 'transfer-fee-fingerprint',
            fingerprintVersion: 1,
          ),
        ],
      );
      const fromKey = ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.account,
        sourceEntityKey: 'account:cash',
      );
      const toKey = ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.account,
        sourceEntityKey: 'account:bank',
      );
      final review = await fixture.service.review(
        plan,
        temporaryMappings: {fromKey: 'cash', toKey: 'bank'},
      );

      final result = await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: review.effectiveMappings,
          selectedGroupIndexes: const {0},
        ),
      );

      expect(result.batch?.importedGroupCount, 1);
      final lines = await fixture.database
          .select(fixture.database.transactionLines)
          .get();
      expect(
        lines.map((line) => (line.role, line.amountMinor)),
        containsAll([
          (TransactionRole.settlementOut, 2700),
          (TransactionRole.settlementIn, 2700),
          (TransactionRole.fee, 300),
        ]),
      );
      expect(
        (await fixture.accounts.findById('cash'))?.balance,
        Money.parse('-30', currency: Currency.cny),
      );
      expect(
        (await fixture.accounts.findById('bank'))?.balance,
        Money.parse('27', currency: Currency.cny),
      );
    },
  );

  test(
    'a later ledger failure rolls back earlier groups and batch rows',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      final base = _expenseRefundAndNoAccountIncomePlan();
      final invalidPlan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: base.sourceEntities,
        groups: [
          base.groups.first,
          ImportTransactionGroupDraft(
            topLevel: ImportTransferDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('10', currency: Currency.cny),
              fromAccount: _accountReference('cash'),
              toAccount: _accountReference('cash'),
              occurredAt: DateTime(2026, 4, 6),
            ),
            sourceOperationKey: 'operation-invalid',
            sourceOperationFingerprint: 'fingerprint-invalid',
            fingerprintVersion: 1,
          ),
        ],
      );
      await fixture.saveMappings(invalidPlan.sourceEntities);
      final review = await fixture.service.review(invalidPlan);

      await expectLater(
        () => fixture.service.commit(
          ImportCommitCommand(
            plan: invalidPlan,
            mappings: review.effectiveMappings,
            selectedGroupIndexes: {0, 1},
          ),
        ),
        throwsA(
          isA<ImportWorkflowException>()
              .having(
                (error) => error.code,
                'code',
                ImportErrorCode.commitFailed.code,
              )
              .having((error) => error.groupIndex, 'groupIndex', 1)
              .having(
                (error) => error.cause,
                'cause',
                isA<BusinessException>(),
              ),
        ),
      );

      final records = <LogRecord>[];
      final subscription = Logger.root.onRecord.listen((record) {
        if (record.error != null) records.add(record);
      });
      addTearDown(subscription.cancel);
      final viewModel = _preparedViewModel(fixture, review);
      expect(
        await viewModel.commitSelectedGroups(),
        isA<ImportActionFailure<ImportCommitResult>>(),
      );
      expect(records, hasLength(1));
      expect(records.single.level, Level.WARNING);
      expect(records.single.loggerName, 'feature.import');
      expect(records.single.message, contains('group 2'));
      expect(
        records.single.message,
        contains(ImportErrorCode.commitFailed.code),
      );
      expect(records.single.error, isA<BusinessException>());
      expect(records.single.stackTrace, isNotNull);

      expect(
        await fixture.database.select(fixture.database.transactions).get(),
        isEmpty,
      );
      expect(
        await fixture.database.select(fixture.database.importBatches).get(),
        isEmpty,
      );
      expect(
        (await fixture.accounts.findById('cash'))?.balance,
        Money.zero(Currency.cny),
      );
    },
  );

  test(
    'review edits and group mapping overrides keep source identity at commit',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      await _insertAccount(fixture.database, 'card', '银行卡', AccountType.asset);
      final base = _expenseRefundAndNoAccountIncomePlan();
      final original = base.groups.first;
      final edited = original.copyWith(
        topLevel: applyImportDraftEdit(
          original.topLevel,
          ImportDraftEdit(
            amount: Money.parse('80', currency: Currency.cny),
            occurredAt: DateTime(2026, 4, 9, 8, 30),
            postedAt: DateTime(2026, 4, 10),
            note: const Patch.set('审阅后修正'),
          ),
        ),
        children: const [],
      );
      final plan = base.copyWith(groups: [edited]);
      await fixture.saveMappings(plan.sourceEntities);
      const accountKey = ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.account,
        sourceEntityKey: 'account:cash',
      );
      final review = await fixture.service.review(
        plan,
        groupMappingOverrides: {
          0: {accountKey: 'card'},
        },
      );

      final result = await fixture.service.commit(
        ImportCommitCommand(
          plan: review.plan,
          mappings: review.effectiveMappings,
          groupMappingOverrides: review.groupMappingOverrides,
          selectedGroupIndexes: const {0},
        ),
      );

      expect(result.batch?.importedGroupCount, 1);
      expect(
        (await fixture.accounts.findById('cash'))?.balance,
        Money.zero(Currency.cny),
      );
      expect(
        (await fixture.accounts.findById('card'))?.balance,
        Money.parse('-80', currency: Currency.cny),
      );
      final transaction =
          (await fixture.database.select(fixture.database.transactions).get())
              .single;
      expect(transaction.occurredAt, DateTime(2026, 4, 9, 8, 30));
      expect(transaction.postedAt, DateTime(2026, 4, 10));
      expect(transaction.note, '审阅后修正');
      final item = (await fixture.service.findBatchItems(
        result.batch!.id,
      )).single;
      expect(
        item.sourceOperationFingerprint,
        original.sourceOperationFingerprint,
      );
      expect(item.sourceOperationKey, original.sourceOperationKey);
    },
  );

  test('ordinary warnings require confirmation before commit', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.database.close);
    final base = _expenseRefundAndNoAccountIncomePlan();
    final plan = base.copyWith(
      groups: [
        base.groups.first.copyWith(
          children: const [],
          issues: const [
            ImportIssue(
              code: 'review_warning',
              message: '请确认解析结果。',
              severity: ImportIssueSeverity.warning,
            ),
          ],
        ),
      ],
    );
    await fixture.saveMappings(plan.sourceEntities);
    final review = await fixture.service.review(plan);

    final skipped = await fixture.service.commit(
      ImportCommitCommand(
        plan: plan,
        mappings: review.effectiveMappings,
        selectedGroupIndexes: const {0},
      ),
    );
    expect(skipped.batch, isNull);

    final committed = await fixture.service.commit(
      ImportCommitCommand(
        plan: plan,
        mappings: review.effectiveMappings,
        selectedGroupIndexes: const {0},
        confirmedWarningIndexes: const {0},
      ),
    );
    expect(committed.batch?.importedGroupCount, 1);
  });

  test(
    'duplicate source operation keys block only conflicting groups',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      final base = _expenseRefundAndNoAccountIncomePlan();
      final duplicate = ImportTransactionGroupDraft(
        topLevel: base.groups.first.topLevel,
        children: base.groups.first.children,
        sourceOperationKey: base.groups.first.sourceOperationKey,
        sourceOperationFingerprint: 'fingerprint-duplicate',
        fingerprintVersion: base.groups.first.fingerprintVersion,
      );
      final plan = base.copyWith(
        groups: [base.groups.first, duplicate, base.groups.last],
      );
      await fixture.saveMappings(plan.sourceEntities);

      final review = await fixture.service.review(plan);
      expect(review.groups[0].isBlocked, isTrue);
      expect(review.groups[1].isBlocked, isTrue);
      expect(review.groups[2].isBlocked, isFalse);
      expect(
        review.groups[0].issues,
        contains(
          isA<ImportIssue>().having(
            (issue) => issue.code,
            'code',
            'duplicate_source_operation_key',
          ),
        ),
      );

      final legalCommit = await fixture.service.commit(
        ImportCommitCommand(
          plan: plan,
          mappings: review.effectiveMappings,
          selectedGroupIndexes: const {2},
        ),
      );
      expect(legalCommit.batch?.importedGroupCount, 1);

      await expectLater(
        () => fixture.service.commit(
          ImportCommitCommand(
            plan: plan,
            mappings: review.effectiveMappings,
            selectedGroupIndexes: const {0},
          ),
        ),
        throwsA(
          isA<ImportWorkflowException>()
              .having(
                (error) => error.code,
                'code',
                ImportErrorCode.selectedGroupBlocked.code,
              )
              .having((error) => error.groupIndex, 'groupIndex', 0),
        ),
      );
    },
  );

  test('mapping suggestions honor each source entity usage role', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.database.close);
    await _insertAccount(
      fixture.database,
      'asset-match',
      '同名账户',
      AccountType.asset,
    );
    await _insertAccount(
      fixture.database,
      'liability-match',
      '同名账户',
      AccountType.liability,
    );
    await _insertAccount(
      fixture.database,
      'debt-match',
      '债务账户',
      AccountType.liability,
      profileKey: 'credit.loan',
    );
    const receiveKey = 'account:同名账户';
    const liabilityKey = 'account:债务账户';
    final plan = ImportParseResult(
      source: ImportSource.yimu,
      sourceEntities: const [
        ImportSourceEntity(
          source: ImportSource.yimu,
          kind: ImportEntityKind.account,
          sourceEntityKey: receiveKey,
          displayName: '同名账户',
          currency: Currency.cny,
        ),
        ImportSourceEntity(
          source: ImportSource.yimu,
          kind: ImportEntityKind.account,
          sourceEntityKey: liabilityKey,
          displayName: '债务账户',
          currency: Currency.cny,
        ),
      ],
      groups: [
        ImportTransactionGroupDraft(
          topLevel: ImportBorrowingDraft(
            bookingRates: testBookingRates(),
            amount: Money.parse('100', currency: Currency.cny),
            liabilityAccount: const ImportAccountReference.source(
              sourceEntityKey: liabilityKey,
              displayName: '债务账户',
            ),
            receiveAccount: const ImportAccountReference.source(
              sourceEntityKey: receiveKey,
              displayName: '同名账户',
            ),
            occurredAt: DateTime(2026, 4, 1),
          ),
          sourceOperationFingerprint: 'borrowing-fingerprint',
          fingerprintVersion: 1,
        ),
      ],
    );

    final review = await fixture.service.review(plan);
    final suggestions = {
      for (final suggestion in review.suggestions)
        suggestion.key.sourceEntityKey: suggestion.targetAccountId,
    };
    expect(suggestions[receiveKey], 'asset-match');
    expect(suggestions[liabilityKey], 'debt-match');
    expect(
      review.effectiveMappings[const ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.account,
        sourceEntityKey: receiveKey,
      )],
      'asset-match',
    );
    expect(
      review.effectiveMappings[const ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.account,
        sourceEntityKey: liabilityKey,
      )],
      'debt-match',
    );
  });

  test('a group mapping repairs a parser missing-account blocker', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.database.close);
    const missingKey = 'review:missing:account:transfer:2:from';
    const categoryKey = 'category:expense:餐饮 / 生鲜';
    final plan = ImportParseResult(
      source: ImportSource.yimu,
      sourceEntities: const [
        ImportSourceEntity(
          source: ImportSource.yimu,
          kind: ImportEntityKind.account,
          sourceEntityKey: missingKey,
          displayName: '缺失转出账户（转账文件第 2 行）',
          isReviewPlaceholder: true,
          currency: Currency.cny,
        ),
        ImportSourceEntity(
          source: ImportSource.yimu,
          kind: ImportEntityKind.category,
          sourceEntityKey: categoryKey,
          displayName: '餐饮 / 生鲜',
          categoryKind: ImportCategoryKind.expense,
          currency: Currency.cny,
        ),
      ],
      groups: [
        ImportTransactionGroupDraft(
          topLevel: ImportExpenseDraft(
            bookingRates: testBookingRates(),
            amount: Money.parse('25.00', currency: Currency.cny),
            paidFrom: const ImportAccountReference.unresolved(
              sourceEntityKey: missingKey,
              displayName: '缺失转出账户（转账文件第 2 行）',
            ),
            category: const ImportCategoryReference(
              sourceEntityKey: categoryKey,
              path: '餐饮 / 生鲜',
              kind: ImportCategoryKind.expense,
            ),
            occurredAt: DateTime(2026, 4, 6),
          ),
          sourceOperationFingerprint: 'missing-account-fingerprint',
          fingerprintVersion: 1,
          issues: const [
            ImportIssue(
              code: 'account_missing',
              message: '来源账户为空。',
              severity: ImportIssueSeverity.blocking,
            ),
          ],
        ),
      ],
    );
    final review = await fixture.service.review(
      plan,
      temporaryMappings: {
        const ImportMappingKey(
          source: ImportSource.yimu,
          entityKind: ImportEntityKind.account,
          sourceEntityKey: missingKey,
        ): 'cash',
        const ImportMappingKey(
          source: ImportSource.yimu,
          entityKind: ImportEntityKind.category,
          sourceEntityKey: categoryKey,
        ): 'food',
      },
    );

    expect(review.groups.single.isBlocked, isFalse);
    expect(review.groups.single.canSelect, isTrue);
    expect(review.suggestions, isEmpty);
  });

  test(
    'review ignores an archived default and uses a unique compatible match',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      const entity = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:cash',
        displayName: '现金',
        currency: Currency.cny,
      );
      await fixture.seedMapping(entity: entity, targetAccountId: 'cash');
      final cash = await fixture.accounts.findById('cash');
      cash!.archive(DateTime(2026, 4, 7));
      await fixture.accounts.save(cash);
      await _insertAccount(
        fixture.database,
        'replacement-cash',
        '现金',
        AccountType.asset,
      );
      final plan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [entity],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportTransferDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('10.00', currency: Currency.cny),
              fromAccount: const ImportAccountReference.source(
                sourceEntityKey: 'account:cash',
                displayName: '现金',
              ),
              toAccount: const ImportAccountReference.source(
                sourceEntityKey: 'account:cash',
                displayName: '现金',
              ),
              occurredAt: DateTime(2026, 4, 6),
            ),
            sourceOperationFingerprint: 'archived-target-fingerprint',
            fingerprintVersion: 1,
          ),
        ],
      );

      final review = await fixture.service.review(plan);

      expect(
        review.targets.singleWhere((target) => target.id == 'cash').isArchived,
        isTrue,
      );
      expect(review.groups.single.isBlocked, isFalse);
      expect(
        review.effectiveMappings[ImportMappingKey.fromEntity(entity)],
        'replacement-cash',
      );
      expect(
        review.plannedCreations,
        isNot(contains(ImportMappingKey.fromEntity(entity))),
      );
    },
  );

  test(
    'blocks a source entity whose target descriptor constraints conflict',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.database.close);
      const entity = ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:conflicted',
        displayName: '冲突账户',
        hasTargetDescriptorConflict: true,
        currency: Currency.cny,
      );
      final plan = ImportParseResult(
        source: ImportSource.yimu,
        sourceEntities: const [entity],
        groups: [
          ImportTransactionGroupDraft(
            topLevel: ImportTransferDraft(
              bookingRates: testBookingRates(),
              amount: Money.parse('10', currency: Currency.cny),
              fromAccount: const ImportAccountReference.source(
                sourceEntityKey: 'account:conflicted',
                displayName: '冲突账户',
              ),
              toAccount: const ImportAccountReference.source(
                sourceEntityKey: 'account:conflicted',
                displayName: '冲突账户',
              ),
              occurredAt: DateTime(2026, 4, 6),
            ),
            sourceOperationFingerprint: 'conflicted-descriptor-fingerprint',
            fingerprintVersion: 1,
          ),
        ],
      );

      final review = await fixture.service.review(plan);

      expect(review.groups.single.isBlocked, isTrue);
      expect(review.mappingItems.single.action, ImportMappingAction.unresolved);
      expect(
        review.mappingItems.single.issues.map((issue) => issue.code),
        contains('source_entity_target_descriptor_conflict'),
      );
      expect(review.mappingItems.single.creationOptions, isEmpty);
      expect(review.mappingItems.single.existingTargetOptions, isEmpty);
    },
  );
}

ImportViewModel _preparedViewModel(_Fixture fixture, ImportPlanReview review) {
  final initialState = ImportPageState.initial().copyWith(
    phase: ImportPagePhase.review,
    plan: review.plan,
    review: review,
    selectedGroupIndexes: {0, 1},
    mappingConfirmed: true,
    previewReady: true,
  );
  final container = ProviderContainer(
    overrides: [
      testLedgerConfigurationOverride(),
      bookSelectionTestOverride,
      bookListTestOverride,
      importWorkflowAppServiceProvider.overrideWithValue(fixture.service),
      importViewModelProvider.overrideWith(
        () => _PreparedImportViewModel(initialState),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container.read(importViewModelProvider.notifier);
}

class _PreparedImportViewModel extends ImportViewModel {
  _PreparedImportViewModel(this.initialState);

  final ImportPageState initialState;

  @override
  ImportPageState build() => initialState;
}

class _Fixture {
  _Fixture._({
    required this.database,
    required this.accounts,
    required this.mappings,
    required this.service,
  });

  final AppDatabase database;
  final DriftAccountRepository accounts;
  final DriftImportMappingRepository mappings;
  final ImportWorkflowAppServiceImpl service;

  static Future<_Fixture> create({
    Future<RecognitionRuleCatalog> Function()? loadRules,
  }) async {
    final database = createTestDatabase();
    await _insertAccount(database, 'cash', '现金', AccountType.asset);
    await _insertAccount(database, 'food', '餐饮 / 生鲜', AccountType.expense);
    await _insertAccount(database, 'salary', '收入 / 工资', AccountType.income);

    final ids = SequentialIdGenerator(prefix: 'import');
    final runner = DriftTransactionRunner(database);
    final accounts = DriftAccountRepository(database);
    final postings = DriftPostingRepository(
      database,
      baseCurrency: Currency.cny,
    );
    final systemAccounts = DriftSystemAccountResolver(database);
    final writer = TransactionLedgerWriter(
      baseCurrency: Currency.cny,
      bookRepository: FakeBookRepository(),
      transactionRunner: runner,
      transactionRepository: postings,
      transactionGroupRepository: postings,
      accountRepository: accounts,
      transactionTagRepository: FakeTransactionTagRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
    );
    final posting = TransactionPostingAppServiceImpl(
      accountRepository: accounts,
      transactionGroupRepository: postings,
      systemAccountResolver: systemAccounts,
      ledgerWriter: writer,
      idGenerator: ids,
    );
    final editing = TransactionEditAppServiceImpl(
      accountRepository: accounts,
      transactionGroupRepository: postings,
      systemAccountResolver: systemAccounts,
      ledgerWriter: writer,
      idGenerator: ids,
    );
    final accountQuery = AccountQueryServiceImpl(
      accounts: DriftAccountQueryRepository(database),
    );
    final transactionQuery = TransactionQueryServiceImpl(
      baseCurrency: Currency.cny,
      transactionRead: DriftTransactionReadRepository(
        database,
        baseCurrency: Currency.cny,
      ),
      entryRead: DriftEntryReadRepository(database, baseCurrency: Currency.cny),
      lineRead: DriftTransactionLineReadRepository(
        database,
        baseCurrency: Currency.cny,
      ),
      accountQuery: accountQuery,
      counterpartyRepository: FakeCounterpartyRepository(),
      metricsSource: DriftLedgerMetricsSource(database),
    );
    final ledgerPosting = LedgerPostingService(
      accountRepository: accounts,
      systemAccountResolver: systemAccounts,
      postingEngine: PostingEngine(idGenerator: ids),
      accountPostingService: const DefaultAccountPostingService(),
      accountRolePolicy: AccountRolePolicy(accountRepository: accounts),
    );
    final accountCommands = AccountAppServiceImpl(
      accounts,
      bookRepository: FakeBookRepository(),
      transactionRunner: runner,
      ledgerPostingService: ledgerPosting,
      transactionRepository: postings,
      idGenerator: ids,
    );
    final categoryCommands = CategoryAppServiceImpl(
      repository: accounts,
      transactionRepository: postings,
      transactionRunner: runner,
      idGenerator: ids,
      baseCurrency: Currency.cny,
    );
    final advances = AdvanceOrchestrationAppServiceImpl(
      cases: DriftAdvanceCaseRepository(database),
      ledger: LedgerAdvancePort(
        posting: posting,
        editing: editing,
        groups: postings,
      ),
      transactionRunner: runner,
      idGenerator: ids,
    );
    final ledger = LedgerImportPort(
      baseCurrency: Currency.cny,
      posting: posting,
      editing: editing,
      transactions: transactionQuery,
      accounts: accountQuery,
      accountCommands: accountCommands,
      categoryCommands: categoryCommands,
      systemAccounts: systemAccounts,
      advances: advances,
      creditAccounts: CreditAccountAppServiceImpl(
        ledgerForCurrency: CreditLedgerAccountLookup(accounts.findById),
        ledger: LedgerCreditAccountPort(
          accountCommands,
          accountDeletion: accountCommands,
        ),
        creditAccounts: DriftCreditAccountRepository(database),
        bills: DriftBillRepository(database),
        installments: DriftInstallmentRepository(database),
        repayments: DriftRepaymentRepository(database),
        suppressions: DriftBillGenerationSuppressionRepository(database),
        billSources: DriftCreditBillSourceRepository(database),
        transactionRunner: runner,
        idGenerator: ids,
      ),
    );
    final mappings = DriftImportMappingRepository(database);
    return _Fixture._(
      database: database,
      accounts: accounts,
      mappings: mappings,
      service: ImportWorkflowAppServiceImpl(
        baseCurrency: Currency.cny,
        loadRules: loadRules,
        mappings: mappings,
        batches: DriftImportBatchRepository(database),
        ledger: ledger,
        transactionRunner: runner,
        idGenerator: ids,
        now: () => DateTime(2026, 4, 6),
      ),
    );
  }

  Future<void> saveMappings(List<ImportSourceEntity> entities) async {
    for (final entity in entities) {
      final targetId = switch (entity.sourceEntityKey) {
        'account:cash' => 'cash',
        'category:expense:餐饮 / 生鲜' => 'food',
        'category:income:收入 / 工资' => 'salary',
        _ => throw StateError('Unknown test entity ${entity.sourceEntityKey}'),
      };
      await seedMapping(entity: entity, targetAccountId: targetId);
    }
  }

  Future<void> seedMapping({
    required ImportSourceEntity entity,
    required String targetAccountId,
  }) async {
    final now = DateTime(2026, 4, 6);
    await mappings.upsert(
      ImportEntityMapping(
        id: 'seed:${entity.kind.name}:${entity.sourceEntityKey}',
        source: entity.source,
        entityKind: entity.kind,
        sourceEntityKey: entity.sourceEntityKey,
        targetAccountId: targetAccountId,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }
}

ImportParseResult _singleExpensePlan({
  ImportSourceEntity account = const ImportSourceEntity(
    source: ImportSource.wechat,
    kind: ImportEntityKind.account,
    sourceEntityKey: 'account:cash',
    displayName: '现金',
    currency: Currency.cny,
  ),
  ImportCategoryReference category = _expenseCategory,
  String? note,
}) => ImportParseResult(
  source: account.source,
  sourceEntities: [
    account,
    if (!category.isInferred)
      ImportSourceEntity(
        source: account.source,
        kind: ImportEntityKind.category,
        sourceEntityKey: category.sourceEntityKey!,
        displayName: category.path,
        categoryKind: category.kind,
        currency: Currency.cny,
      ),
  ],
  groups: [
    ImportTransactionGroupDraft(
      topLevel: ImportExpenseDraft(
        bookingRates: testBookingRates(),
        amount: Money.parse('25', currency: Currency.cny),
        paidFrom: ImportAccountReference.source(
          sourceEntityKey: account.sourceEntityKey,
          displayName: account.displayName,
        ),
        category: category,
        occurredAt: DateTime(2026, 4, 5),
        note: note,
      ),
      sourceOperationKey: 'single-operation',
      sourceOperationFingerprint: 'single-fingerprint',
      fingerprintVersion: 1,
    ),
  ],
);

ImportParseResult _expenseRefundAndNoAccountIncomePlan() {
  return ImportParseResult(
    source: ImportSource.yimu,
    sourceEntities: const [
      ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:cash',
        displayName: '现金',
        currency: Currency.cny,
      ),
      ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.category,
        sourceEntityKey: 'category:expense:餐饮 / 生鲜',
        displayName: '餐饮 / 生鲜',
        categoryKind: ImportCategoryKind.expense,
        currency: Currency.cny,
      ),
      ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.category,
        sourceEntityKey: 'category:income:收入 / 工资',
        displayName: '收入 / 工资',
        categoryKind: ImportCategoryKind.income,
        currency: Currency.cny,
      ),
    ],
    groups: [
      ImportTransactionGroupDraft(
        topLevel: ImportExpenseDraft(
          bookingRates: testBookingRates(),
          amount: Money.parse('70', currency: Currency.cny),
          paidFrom: _accountReference('cash'),
          category: _expenseCategory,
          occurredAt: DateTime(2026, 4, 4, 12, 55),
          postedAt: DateTime(2026, 4, 5),
          note: '生鲜',
        ),
        children: [
          ImportRefundDraft(
            bookingRates: testBookingRates(),
            amount: Money.parse('2', currency: Currency.cny),
            refundTo: _accountReference('cash'),
            occurredAt: DateTime(2026, 4, 4, 13),
          ),
        ],
        sourceOperationKey: 'operation-expense',
        sourceOperationFingerprint: 'fingerprint-expense',
        fingerprintVersion: 1,
      ),
      ImportTransactionGroupDraft(
        topLevel: ImportIncomeDraft(
          bookingRates: testBookingRates(),
          amount: Money.parse('1500', currency: Currency.cny),
          receiveAccount: const ImportAccountReference.explicitNone(),
          category: _incomeCategory,
          occurredAt: DateTime(2026, 3, 11, 10, 19),
          isExcludedFromBudget: true,
        ),
        sourceOperationKey: 'operation-income',
        sourceOperationFingerprint: 'fingerprint-income',
        fingerprintVersion: 1,
      ),
    ],
  );
}

const _expenseCategory = ImportCategoryReference(
  sourceEntityKey: 'category:expense:餐饮 / 生鲜',
  path: '餐饮 / 生鲜',
  kind: ImportCategoryKind.expense,
);

const _incomeCategory = ImportCategoryReference(
  sourceEntityKey: 'category:income:收入 / 工资',
  path: '收入 / 工资',
  kind: ImportCategoryKind.income,
);

ImportAccountReference _accountReference(String name) {
  return ImportAccountReference.source(
    sourceEntityKey: 'account:$name',
    displayName: name,
  );
}

Future<void> _insertAccount(
  AppDatabase database,
  String id,
  String name,
  AccountType type, {
  String? profileKey,
  String currencyCode = 'CNY',
}) {
  final effectiveProfileKey =
      profileKey ??
      switch (type) {
        AccountType.asset => 'ledger.fund',
        AccountType.liability => 'ledger.payable',
        _ => null,
      };
  final subtype = switch ((type, effectiveProfileKey)) {
    (AccountType.asset, 'ledger.fund') => AccountSubtype.fund,
    (AccountType.asset, _) => AccountSubtype.receivable,
    (AccountType.liability, 'credit.loan') => AccountSubtype.loan,
    (AccountType.liability, _) => AccountSubtype.payable,
    _ => null,
  };
  return database
      .into(database.accounts)
      .insert(
        AccountsCompanion.insert(
          id: id,
          currencyCode: Value(currencyCode),
          name: name,
          accountType: type,
          accountSubtype: Value(subtype),
          accountProfileKey: Value(effectiveProfileKey),
        ),
      );
}
