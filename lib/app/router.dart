import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/shared/app_appearance_settings.dart';
import '../feature/shared/view_model/app_settings_view_model.dart';
import '../feature/credit/page/installment_operations_page.dart';
import '../feature/credit/page/installment_products_page.dart';
import '../feature/credit/page/installment_product_edit_page.dart';
import 'package:go_router/go_router.dart';

import 'app_shell.dart';
import '../feature/investment/page/investment_page.dart';
import '../feature/investment/page/holding_detail_page.dart';
import '../feature/investment/page/investment_form_page.dart';
import '../feature/investment/page/investment_platforms_page.dart';
import '../feature/investment/view_model/investment_form_view_model.dart';
import '../application/investment/investment_query_api.dart';
import '../application/ledger/ledger_query_api.dart';
import '../application/orchestration/orchestration_command_api.dart';
import '../core/time/month_key.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import '../showcase/showcase_page.dart';
import '../feature/account/page/account_detail_page.dart';
import '../feature/account/page/account_bills_page.dart';
import '../feature/account/page/account_installments_page.dart';
import '../feature/account/page/account_reconciliation_page.dart';
import '../feature/account/page/account_form_page.dart';
import '../feature/account/page/accounts_page.dart';
import '../feature/account/page/asset_view_form_page.dart';
import '../feature/account/page/asset_views_page.dart';
import '../application/analytics/analytics_query_api.dart';
import '../feature/account/page/archived_accounts_page.dart';
import '../feature/account/presentation/account_creation_presets.dart';
import '../feature/amortization/page/amortization_detail_page.dart';
import '../feature/amortization/page/amortization_configuration_edit_page.dart';
import '../feature/amortization/page/amortization_plans_page.dart';
import '../feature/category/page/categories_page.dart';
import '../feature/tag/page/tags_page.dart';
import '../feature/book/page/books_page.dart';
import '../feature/category/page/category_form_page.dart';
import '../feature/counterparty/page/counterparties_page.dart';
import '../feature/calendar/page/calendar_page.dart';
import '../feature/calendar/page/calendar_bills_page.dart';
import '../feature/budget/page/budget_page.dart';
import '../feature/home/page/home_page.dart';
import '../feature/icon_management/page/icon_management_page.dart';
import '../feature/credit/page/installment_contract_edit_page.dart';
import '../feature/credit/page/bill_conversion_installment_form_page.dart';
import '../feature/credit/page/bill_detail_page.dart';
import '../feature/credit/page/bill_edit_page.dart';
import '../feature/credit/page/bill_repayment_form_page.dart';
import '../feature/credit/page/installment_detail_page.dart';
import '../feature/credit/page/installment_form_page.dart';
import '../feature/credit/page/installment_repayment_form_page.dart';
import '../feature/credit/page/loan_calculator_page.dart';
import '../feature/credit/page/repayment_form_page.dart';
import '../feature/credit/page/unattributed_repayment_form_page.dart';
import '../feature/placeholder/page/placeholder_page.dart';
import '../feature/statistics/page/statistics_category_page.dart';
import '../feature/statistics/page/statistics_page.dart';
import '../feature/statistics/page/statistics_transactions_page.dart';
import '../feature/statistics/view_model/statistics_view_model.dart';
import '../feature/profile/page/manual_article_page.dart';
import '../feature/profile/page/manual_page.dart';
import '../feature/import/page/import_page.dart';
import '../feature/import/presentation/import_presentation.dart';
import '../feature/insurance/page/commercial_insurance_detail_page.dart';
import '../feature/insurance/page/commercial_insurance_form_page.dart';
import '../feature/insurance/page/commercial_insurance_responsibilities_page.dart';
import '../feature/insurance/page/commercial_insurance_list_page.dart';
import '../feature/insurance/page/insurance_members_page.dart';
import '../feature/insurance/page/insurance_overview_page.dart';
import '../feature/insurance/page/insured_person_form_page.dart';
import '../feature/insurance/page/member_coverage_page.dart';
import '../feature/insurance/page/social_insurance_detail_page.dart';
import '../feature/insurance/page/social_insurance_form_page.dart';
import '../feature/profile/page/data_cleanup_page.dart';
import '../feature/profile/page/backup_page.dart';
import '../feature/profile/page/log_viewer_page.dart';
import '../feature/profile/page/profile_page.dart';
import '../feature/profile/page/notification_center_page.dart';
import '../feature/profile/page/reference_rates_page.dart';
import '../feature/profile/page/settings_page.dart';
import '../feature/profile/page/navigation_appearance_page.dart';
import '../feature/profile/page/header_appearance_page.dart';
import '../feature/profile/page/theme_appearance_page.dart';
import '../feature/profile/page/software_version_page.dart';
import '../feature/transaction/page/refund_form_page.dart';
import '../feature/transaction/page/advance_settlement_form_page.dart';
import '../feature/transaction/page/advance_edit_form_page.dart';
import '../feature/transaction/page/advance_form_page.dart';
import '../feature/transaction/page/advance_collection_form_page.dart';
import '../feature/transaction/page/receivable_payable_form_pages.dart';
import '../feature/transaction/page/transaction_detail_page.dart';
import '../feature/transaction/page/filtered_transactions_page.dart';
import '../feature/transaction/page/transaction_form_page.dart';
import '../feature/transaction/presentation/transaction_form_prefill.dart';
import '../feature/capture/page/capture_review_page.dart';
import '../feature/transaction/view_model/filtered_transactions/filtered_transactions_view_model.dart';

import '../feature/recognition_rules/page/recognition_rules_page.dart';
import '../feature/recognition_rules/page/recognition_rule_editor_page.dart';
import '../application/intake/intake_rules_api.dart' show RecognitionRuleKind;

import 'app_error_boundary.dart' show appNavigatorKey;

final appRouter = GoRouter(
  navigatorKey: appNavigatorKey,
  routes: [
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (context, state) => const HomePage()),
        GoRoute(
          path: '/investment',
          builder: (context, state) => const InvestmentPage(),
        ),
        GoRoute(
          path: '/account',
          builder: (context, state) => const AccountsPage(),
        ),
        GoRoute(
          path: '/calendar',
          builder: (context, state) => const CalendarPage(),
        ),
        GoRoute(
          path: '/statistics',
          builder: (context, state) => const StatisticsPage(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfilePage(),
        ),
      ],
    ),
    GoRoute(
      path: '/investment/archived',
      builder: (context, state) => const InvestmentPage(archived: true),
    ),
    GoRoute(
      path: '/investment/platforms',
      builder: (context, state) => const InvestmentPlatformsPage(),
    ),
    GoRoute(
      path: '/investment/platforms/archived',
      builder: (context, state) =>
          const InvestmentPlatformsPage(archived: true),
    ),
    GoRoute(
      path: '/investment/platform/new',
      builder: (context, state) => InvestmentFormPage(
        target: _investmentFormTarget(InvestmentFormMode.platform),
      ),
    ),
    GoRoute(
      path: '/investment/platform/:platformId/edit',
      builder: (context, state) => InvestmentFormPage(
        target: _investmentFormTarget(
          InvestmentFormMode.platform,
          platformId: state.pathParameters['platformId'],
        ),
      ),
    ),
    GoRoute(
      path: '/investment/platform/:platformId/account',
      builder: (context, state) => InvestmentFormPage(
        target: _investmentFormTarget(
          InvestmentFormMode.account,
          platformId: state.pathParameters['platformId'],
        ),
      ),
    ),
    GoRoute(
      path: '/investment/holding/new',
      builder: (context, state) => InvestmentFormPage(
        target: _investmentFormTarget(InvestmentFormMode.holding),
      ),
    ),
    GoRoute(
      path: '/investment/platform/:platformId/holding/new',
      builder: (context, state) => InvestmentFormPage(
        target: _investmentFormTarget(
          InvestmentFormMode.holding,
          platformId: state.pathParameters['platformId'],
        ),
      ),
    ),
    GoRoute(
      path: '/investment/holding/:platformId/:productId/:venue',
      builder: (context, state) => HoldingDetailPage(
        holdingKey: (
          platformId: state.pathParameters['platformId']!,
          productId: state.pathParameters['productId']!,
          venue: HoldingVenue.values.byName(state.pathParameters['venue']!),
        ),
      ),
    ),
    GoRoute(
      path: '/investment/holding/:platformId/:productId/:venue/activity/:kind',
      builder: (context, state) => InvestmentFormPage(
        target: _investmentFormTarget(
          InvestmentFormMode.activity,
          platformId: state.pathParameters['platformId'],
          productId: state.pathParameters['productId'],
          venue: HoldingVenue.values.byName(state.pathParameters['venue']!),
          kind: InvestmentActivityKind.values.byName(
            state.pathParameters['kind']!,
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/investment/activity/:id/edit',
      builder: (context, state) => InvestmentFormPage(
        target: _investmentFormTarget(
          InvestmentFormMode.activity,
          activityId: state.pathParameters['id'],
        ),
      ),
    ),
    GoRoute(
      path: '/investment/product/:id/edit',
      builder: (context, state) => InvestmentFormPage(
        target: _investmentFormTarget(
          InvestmentFormMode.product,
          productId: state.pathParameters['id'],
        ),
      ),
    ),
    GoRoute(
      path: '/budget',
      builder: (context, state) =>
          BudgetPage(initialMonth: _monthFromQuery(state.uri.queryParameters)),
      routes: [
        GoRoute(
          path: ':id',
          builder: (context, state) {
            final month = _monthFromQuery(state.uri.queryParameters);
            if (month == null) {
              return const PlaceholderPage(title: '预算月份参数无效');
            }
            return BudgetDetailPage(
              budgetId: state.pathParameters['id']!,
              month: month,
            );
          },
        ),
      ],
    ),
    GoRoute(
      path: '/statistics/transactions',
      builder: (context, state) {
        final query = state.uri.queryParameters;
        final from = DateTime.tryParse(query['from'] ?? '');
        final until = DateTime.tryParse(query['until'] ?? '');
        final scope = switch (query['scope']) {
          'balance' => StatisticsDrilldownScope.balance,
          _ => StatisticsDrilldownScope.cashflow,
        };
        final categoryId = query['categoryId'];
        final category = categoryId == null
            ? null
            : query['categoryScope'] == 'own'
            ? CategorySelection.ownOnly(categoryId)
            : CategorySelection.withDescendants(categoryId);
        final settlementAccountId = query['accountId'];
        final tagId = query['tagId'];
        final accountType = switch (query['accountType']) {
          'income' => AccountType.income,
          'expense' => AccountType.expense,
          _ => null,
        };
        final untaggedOnly = query['untagged'] == '1';
        if (until == null ||
            (categoryId == null &&
                settlementAccountId == null &&
                tagId == null &&
                !untaggedOnly)) {
          return const PlaceholderPage(title: '统计流水参数无效');
        }
        return StatisticsTransactionsPage(
          title: query['title'] ?? '统计流水',
          category: category,
          settlementAccountId: settlementAccountId,
          tagId: tagId,
          untaggedOnly: untaggedOnly,
          occurredFrom: from,
          occurredUntil: until,
          scope: scope,
          accountType: accountType,
        );
      },
    ),
    GoRoute(
      path: '/statistics/category',
      builder: (context, state) {
        final query = state.uri.queryParameters;
        final categoryId = query['categoryId'];
        final from = DateTime.tryParse(query['from'] ?? '');
        final until = DateTime.tryParse(query['until'] ?? '');
        final categoryType = switch (query['categoryKind']) {
          'income' => AccountType.income,
          'expense' => AccountType.expense,
          _ => null,
        };
        if (categoryId == null ||
            from == null ||
            until == null ||
            !until.isAfter(from) ||
            categoryType == null) {
          return const PlaceholderPage(title: '分类构成参数无效');
        }
        return StatisticsCategoryPage(
          categoryId: categoryId,
          categoryType: categoryType,
          from: from,
          until: until,
        );
      },
    ),
    GoRoute(path: '/import', builder: (context, state) => const ImportPage()),
    GoRoute(
      path: '/amortizations',
      builder: (context, state) => const AmortizationPlansPage(),
    ),
    GoRoute(
      path: '/amortizations/new',
      redirect: (context, state) =>
          _legacyAmortizationTransactionRoute(state.uri.queryParameters),
    ),
    GoRoute(
      path: '/amortizations/:id',
      builder: (context, state) =>
          AmortizationDetailPage(planId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/amortizations/:id/configuration',
      builder: (context, state) => AmortizationConfigurationEditPage(
        planId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/calendar/bills/day',
      builder: (context, state) {
        final date = DateTime.tryParse(state.uri.queryParameters['date'] ?? '');
        if (date == null) {
          return const PlaceholderPage(title: '账单日期参数无效');
        }
        return CalendarDayBillsPage(date: date);
      },
    ),
    GoRoute(
      path: '/calendar/bills/month',
      builder: (context, state) {
        final month = _monthFromQuery(state.uri.queryParameters);
        if (month == null) {
          return const PlaceholderPage(title: '账单月份参数无效');
        }
        return CalendarMonthBillsPage(month: month);
      },
    ),
    GoRoute(
      path: '/import/history',
      builder: (context, state) => const ImportHistoryPage(),
    ),
    GoRoute(
      path: '/import/process/:source',
      builder: (context, state) => ImportProcessPage(
        source: importEntrySourceFromRoute(state.pathParameters['source']),
      ),
    ),
    GoRoute(
      path: '/profile/import',
      builder: (context, state) => const ImportPage(),
    ),
    GoRoute(
      path: '/profile/import-history',
      builder: (context, state) => const ImportHistoryPage(),
    ),
    if (kDebugMode)
      GoRoute(
        path: '/dev/design-system',
        builder: (context, state) => Consumer(
          builder: (context, ref, child) => ShowcasePage(
            appearance:
                ref.watch(appSettingsViewModelProvider).value?.appearance ??
                const AppAppearanceSettings(),
          ),
        ),
      ),
    GoRoute(
      path: '/dev/logs',
      builder: (context, state) => const LogViewerPage(),
    ),
    GoRoute(
      path: '/profile/recognition-rules',
      builder: (context, state) => const RecognitionRulesPage(),
    ),
    GoRoute(
      path: '/profile/recognition-rules/new',
      builder: (context, state) => RecognitionRuleEditorPage(
        initialKind: state.uri.queryParameters['kind'] == 'category'
            ? RecognitionRuleKind.category
            : RecognitionRuleKind.account,
      ),
    ),
    GoRoute(
      path: '/profile/recognition-rules/rule/:id',
      builder: (context, state) =>
          RecognitionRuleEditorPage(ruleId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/capture',
      builder: (context, state) => const CaptureReviewPage(),
    ),
    GoRoute(
      path: '/capture/:id',
      builder: (context, state) =>
          CaptureReviewPage(shareId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/transaction/new',
      builder: (context, state) {
        final query = state.uri.queryParameters;
        final mode = switch (query['mode']) {
          'income' => TransactionFormInitialMode.income,
          'transfer' => TransactionFormInitialMode.transfer,
          'borrowing' => TransactionFormInitialMode.borrowing,
          'lending' => TransactionFormInitialMode.lending,
          _ => TransactionFormInitialMode.expense,
        };
        final kind = _initialAmortizationKindFromQuery(query, mode: mode);
        return TransactionFormPage(
          prefill: state.extra is TransactionFormPrefill
              ? state.extra as TransactionFormPrefill
              : null,
          initialMode: mode,
          initialFromAccountId: query['fromAccountId'],
          initialToAccountId: query['toAccountId'],
          initialLiabilityAccountId: query['liabilityAccountId'],
          initialAmortizationKind: kind,
          initialAmortizationDeferralAccountId: query['deferralAccountId'],
        );
      },
    ),
    GoRoute(
      path: '/transaction/:id',
      builder: (context, state) =>
          TransactionDetailPage(transactionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/transaction/:id/edit',
      builder: (context, state) =>
          TransactionFormPage(editTransactionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/transaction/:id/repayment/edit',
      builder: (context, state) => RepaymentFormPage.edit(
        editTransactionId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/transaction/:id/receivable-collection/edit',
      builder: (context, state) => ReceivableCollectionFormPage(
        transactionId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/transaction/:id/bad-debt/edit',
      builder: (context, state) =>
          BadDebtFormPage(transactionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/transaction/:id/debt-relief/edit',
      builder: (context, state) =>
          DebtReliefFormPage(transactionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/transaction/:id/refund',
      builder: (context, state) =>
          RefundFormPage(parentTransactionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/transaction/:id/refund/edit',
      builder: (context, state) =>
          RefundFormPage.edit(editTransactionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/transaction/:id/amortization-terminate',
      builder: (context, state) => RefundFormPage.amortizationTermination(
        transactionId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/transaction/:id/amortization-terminate/edit',
      builder: (context, state) => RefundFormPage.amortizationTerminationEdit(
        transactionId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/transaction/:id/advance',
      builder: (context, state) =>
          AdvanceFormPage(advanceTransactionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/transaction/:id/reimburse-receipt',
      builder: (context, state) => AdvanceCollectionFormPage(
        advanceTransactionId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/transaction/:id/reimburse-close',
      builder: (context, state) => AdvanceSettlementFormPage(
        advanceTransactionId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/transaction/:id/advance/edit',
      builder: (context, state) =>
          AdvanceEditFormPage(transactionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/assets/views',
      builder: (context, state) => const AssetViewsPage(),
    ),
    GoRoute(
      path: '/assets/views/new',
      builder: (context, state) => AssetViewFormPage(
        copyFrom: state.extra is AssetView ? state.extra as AssetView : null,
      ),
    ),
    GoRoute(
      path: '/assets/views/:viewId/edit',
      builder: (context, state) =>
          AssetViewFormPage(viewId: state.pathParameters['viewId']!),
    ),
    GoRoute(
      path: '/account/new',
      builder: (context, state) => AccountFormPage(
        viewId: state.uri.queryParameters['view'],
        creationPreset: accountCreationPresetForId(
          state.uri.queryParameters['preset'],
        ),
      ),
    ),
    GoRoute(
      path: '/account/archived',
      builder: (context, state) {
        final args = state.extra;
        return ArchivedAccountsPage(
          viewId: args is ArchivedAccountsPageArguments ? args.viewId : null,
          initiallyHideBalances: args is ArchivedAccountsPageArguments
              ? args.initiallyHideBalances
              : args == true,
          accountIds: args is ArchivedAccountsPageArguments
              ? args.accountIds
              : null,
          accountType: args is ArchivedAccountsPageArguments
              ? args.accountType
              : null,
        );
      },
    ),
    GoRoute(
      path: '/account/:id',
      builder: (context, state) =>
          AccountDetailPage(accountId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/account/:id/edit',
      builder: (context, state) =>
          AccountFormPage(accountId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/account/:id/reconcile',
      builder: (context, state) =>
          AccountReconciliationPage(accountId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/account/:id/bills',
      builder: (context, state) =>
          AccountBillsPage(accountId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/account/:id/repayment',
      builder: (context, state) =>
          RepaymentFormPage(liabilityAccountId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/account/:id/receivable-collection',
      builder: (context, state) => ReceivableCollectionFormPage(
        receivableAccountId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/account/:id/bad-debt',
      builder: (context, state) =>
          BadDebtFormPage(receivableAccountId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/account/:id/debt-relief',
      builder: (context, state) =>
          DebtReliefFormPage(liabilityAccountId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/account/:id/unattributed-repayment',
      builder: (context, state) =>
          UnattributedRepaymentFormPage(accountId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/account/:id/installments',
      builder: (context, state) =>
          AccountInstallmentsPage(accountId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/account/:id/amortizations',
      builder: (context, state) => AmortizationPlansPage(
        deferralAccountId: state.pathParameters['id']!,
        initialKind: _amortizationKindFromQuery(state.uri.queryParameters),
      ),
    ),
    GoRoute(
      path: '/account/:id/installments/new',
      builder: (context, state) {
        final lockedInstallmentType =
            switch (state.uri.queryParameters['source']) {
              'disbursement' => InstallmentType.disbursement,
              _ => null,
            };
        return InstallmentFormPage(
          liabilityAccountId: state.pathParameters['id']!,
          lockedInstallmentType: lockedInstallmentType,
        );
      },
    ),
    GoRoute(
      path: '/bills/:billId',
      builder: (context, state) =>
          BillDetailPage(billId: state.pathParameters['billId']!),
    ),
    GoRoute(
      path: '/bills/:billId/edit',
      builder: (context, state) =>
          BillEditPage(billId: state.pathParameters['billId']!),
    ),
    GoRoute(
      path: '/bills/:billId/repay',
      builder: (context, state) =>
          BillRepaymentFormPage(billId: state.pathParameters['billId']!),
    ),
    GoRoute(
      path: '/repayments/:repaymentId/edit',
      builder: (context, state) => BillRepaymentFormPage.edit(
        repaymentId: state.pathParameters['repaymentId']!,
        resultTransactionId: state.uri.queryParameters['transactionId'],
      ),
    ),
    GoRoute(
      path: '/bills/:billId/installment',
      builder: (context, state) => BillConversionInstallmentFormPage(
        billId: state.pathParameters['billId']!,
      ),
    ),
    GoRoute(
      path: '/installments/:contractId',
      builder: (context, state) => InstallmentDetailPage(
        contractId: state.pathParameters['contractId']!,
      ),
    ),
    GoRoute(
      path: '/installments/:contractId/edit',
      builder: (context, state) => InstallmentContractEditPage(
        contractId: state.pathParameters['contractId']!,
      ),
    ),
    GoRoute(
      path: '/installments/:contractId/repricing',
      builder: (context, state) => InstallmentRepricingPage(
        contractId: state.pathParameters['contractId']!,
      ),
    ),
    GoRoute(
      path: '/installments/:contractId/interest-adjustments',
      builder: (context, state) => InstallmentInterestAdjustmentsPage(
        contractId: state.pathParameters['contractId']!,
      ),
    ),
    GoRoute(
      path: '/installments/:contractId/repay',
      builder: (context, state) => InstallmentRepaymentFormPage(
        contractId: state.pathParameters['contractId']!,
      ),
    ),
    GoRoute(
      path: '/category',
      builder: (context, state) => const CategoriesPage(),
    ),
    GoRoute(
      path: '/insurance',
      builder: (context, state) => const InsuranceOverviewPage(),
      routes: [
        GoRoute(
          path: 'members',
          builder: (context, state) => const InsuranceMembersPage(),
        ),
        GoRoute(
          path: 'members/new',
          builder: (context, state) => const InsuredPersonFormPage(),
        ),
        GoRoute(
          path: 'members/:id/edit',
          builder: (context, state) =>
              InsuredPersonFormPage(personId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: 'members/:id',
          builder: (context, state) =>
              MemberCoveragePage(insuredPersonId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: 'commercial/new',
          builder: (context, state) => CommercialInsuranceFormPage(
            initialInsuredPersonId: state.uri.queryParameters['personId'],
          ),
        ),
        GoRoute(
          path: 'commercial/:id/edit',
          builder: (context, state) => CommercialInsuranceFormPage(
            insuranceId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: 'commercial/:id/responsibilities',
          builder: (context, state) => CommercialInsuranceResponsibilitiesPage(
            insuranceId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: 'commercial/:id',
          builder: (context, state) => CommercialInsuranceDetailPage(
            insuranceId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: 'policies',
          builder: (context, state) => const CommercialInsuranceListPage(),
        ),
        GoRoute(
          path: 'social/new',
          builder: (context, state) => SocialInsuranceFormPage(
            initialInsuredPersonId: state.uri.queryParameters['personId'],
          ),
        ),
        GoRoute(
          path: 'social/:id/edit',
          builder: (context, state) =>
              SocialInsuranceFormPage(insuranceId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: 'social/:id',
          builder: (context, state) => SocialInsuranceDetailPage(
            insuranceId: state.pathParameters['id']!,
          ),
        ),
      ],
    ),
    GoRoute(path: '/books', builder: (context, state) => const BooksPage()),
    GoRoute(path: '/tags', builder: (context, state) => const TagsPage()),
    GoRoute(
      path: '/counterparties',
      builder: (context, state) => const CounterpartiesPage(),
    ),
    GoRoute(
      path: '/counterparties/:id/transactions',
      builder: (context, state) => FilteredTransactionsPage(
        target: FilteredTransactionTarget.counterparty,
        targetId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/profile/icons',
      builder: (context, state) => const IconManagementPage(),
    ),
    GoRoute(
      path: '/tags/:id/transactions',
      builder: (context, state) => FilteredTransactionsPage(
        target: FilteredTransactionTarget.tag,
        targetId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/profile/notifications',
      builder: (context, state) => const NotificationCenterPage(),
    ),
    GoRoute(
      path: '/profile/settings',
      builder: (context, state) => const SettingsPage(),
    ),
    GoRoute(
      path: '/profile/theme-appearance',
      builder: (context, state) => const ThemeAppearancePage(),
    ),
    GoRoute(
      path: '/profile/navigation-appearance',
      builder: (context, state) => const NavigationAppearancePage(),
    ),
    GoRoute(
      path: '/profile/header-appearance',
      builder: (context, state) => const HeaderAppearancePage(),
    ),
    GoRoute(
      path: '/profile/reference-rates',
      builder: (context, state) => const ReferenceRatesPage(),
    ),
    GoRoute(
      path: '/profile/software-version',
      builder: (context, state) => const SoftwareVersionPage(),
    ),
    GoRoute(
      path: '/profile/installment-guide',
      builder: (context, state) =>
          const ManualArticlePage(slug: 'credit-metrics'),
    ),
    GoRoute(
      path: '/installment-products',
      builder: (context, state) => const InstallmentProductsPage(),
    ),
    GoRoute(
      path: '/installment-products/new',
      builder: (context, state) => const InstallmentProductEditPage(),
    ),
    GoRoute(
      path: '/installment-products/:productId/edit',
      builder: (context, state) => InstallmentProductEditPage(
        productId: state.pathParameters['productId'],
        copy: state.uri.queryParameters['copy'] == 'true',
      ),
    ),
    GoRoute(
      path: '/profile/loan-calculator',
      builder: (context, state) => const LoanCalculatorPage(),
    ),
    GoRoute(
      path: '/profile/manual',
      builder: (context, state) => const ManualPage(),
    ),
    GoRoute(
      path: '/profile/manual/:slug',
      builder: (context, state) =>
          ManualArticlePage(slug: state.pathParameters['slug']!),
    ),
    GoRoute(
      path: '/profile/data-cleanup',
      builder: (context, state) => const DataCleanupPage(),
    ),
    GoRoute(
      path: '/profile/backup',
      builder: (context, state) => const BackupPage(),
    ),
    GoRoute(
      path: '/category/new',
      builder: (context, state) {
        final type = switch (state.uri.queryParameters['type']) {
          'income' => AccountType.income,
          'expense' => AccountType.expense,
          _ => AccountType.expense,
        };
        final parentId = state.uri.queryParameters['parentId'];
        return CategoryFormPage(initialType: type, initialParentId: parentId);
      },
    ),
    GoRoute(
      path: '/category/:id/edit',
      builder: (context, state) =>
          CategoryFormPage(categoryId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/category/:id/transactions',
      builder: (context, state) => FilteredTransactionsPage(
        target: FilteredTransactionTarget.category,
        targetId: state.pathParameters['id']!,
      ),
    ),
  ],
);

InvestmentFormTarget _investmentFormTarget(
  InvestmentFormMode mode, {
  String? platformId,
  String? productId,
  HoldingVenue? venue,
  String? activityId,
  InvestmentActivityKind? kind,
}) => (
  mode: mode,
  platformId: platformId,
  productId: productId,
  venue: venue,
  activityId: activityId,
  kind: kind,
);

DateTime? _monthFromQuery(Map<String, String> query) {
  final value = query['month'];
  if (value == null) return null;
  try {
    return MonthKey.parse(value).start;
  } on FormatException {
    return null;
  }
}

AmortizationKind _amortizationKindFromQuery(Map<String, String> query) {
  return switch (query['kind']) {
    'deferredIncome' => AmortizationKind.deferredIncome,
    _ => AmortizationKind.prepaidExpense,
  };
}

AmortizationKind? _initialAmortizationKindFromQuery(
  Map<String, String> query, {
  required TransactionFormInitialMode mode,
}) {
  if (query['scene'] != 'amortization' && query['kind'] == null) return null;
  return switch (query['kind']) {
    'deferredIncome' => AmortizationKind.deferredIncome,
    'prepaidExpense' => AmortizationKind.prepaidExpense,
    _ =>
      mode == TransactionFormInitialMode.income
          ? AmortizationKind.deferredIncome
          : AmortizationKind.prepaidExpense,
  };
}

String _legacyAmortizationTransactionRoute(Map<String, String> query) {
  final kind = _amortizationKindFromQuery(query);
  return Uri(
    path: '/transaction/new',
    queryParameters: {
      'mode': kind == AmortizationKind.deferredIncome ? 'income' : 'expense',
      'scene': 'amortization',
      'kind': kind.name,
      'deferralAccountId': ?query['deferralAccountId'],
    },
  ).toString();
}
