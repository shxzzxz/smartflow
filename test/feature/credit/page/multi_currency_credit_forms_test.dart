import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/feature/credit/page/bill_conversion_installment_form_page.dart';
import 'package:smartflow/feature/credit/page/bill_repayment_form_page.dart';
import 'package:smartflow/feature/credit/page/loan_configuration_page.dart';
import 'package:smartflow/feature/credit/provider/bill_query_providers.dart';
import 'package:smartflow/feature/shared/provider/booking_quote_provider.dart';
import 'package:smartflow/feature/shared/provider/ledger_query_providers.dart';

import '../../../helper/ledger_configuration_override.dart';

void main() {
  testWidgets('foreign bill repayment renders without missing allocations', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          billDetailProvider.overrideWith(
            (ref, id) async => _bill(Currency.usd),
          ),
          accountsForSelectionPurposeProvider.overrideWith(
            (ref, purpose) => Stream.value([]),
          ),
          bookingQuotesProvider.overrideWith(
            (ref) => Stream.value((checkedAt: null, quotes: const {})),
          ),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const BillRepaymentFormPage(billId: 'bill'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('分摊结果'), findsOneWidget);
  });

  for (final currency in [Currency.usd, Currency.jpy]) {
    testWidgets(
      '${currency.code} bill conversion preserves currency in configuration',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              billDetailProvider.overrideWith(
                (ref, id) async => _bill(currency),
              ),
            ],
            child: MaterialApp(
              theme: SmartFlowTheme.light(),
              home: const BillConversionInstallmentFormPage(billId: 'bill'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('自定义'));
        await tester.tap(find.text('自定义'));
        await tester.pumpAndSettle();
        final configuration = tester.widget<LoanConfigurationPage>(
          find.byType(LoanConfigurationPage),
        );
        expect(configuration.installment!.principal!.currency, currency);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

BillDetailReadModel _bill(Currency currency) {
  final principal = Money(minorUnits: 100 * currency.scale, currency: currency);
  final zero = Money.zero(currency);
  return BillDetailReadModel(
    summary: BillSummaryReadModel(
      id: 'bill',
      accountId: 'credit',
      period: BillPeriod(year: 2026, month: 12),
      status: BillStatus.billed,
      expectedPrincipal: principal,
      expectedInterest: zero,
      expectedFee: zero,
      pendingPrincipal: principal,
      itemCount: 1,
      overdueItemCount: 0,
    ),
    items: [
      BillItemReadModel(
        id: 'item',
        itemType: BillItemType.consumption,
        status: BillItemStatus.pending,
        repaymentDate: DateTime(2026, 12, 20),
        expectedPrincipal: principal,
        expectedInterest: zero,
        expectedFee: zero,
        allocated: RepaymentAmountDto.zeroFor(currency),
        isOverdue: false,
      ),
    ],
    repayments: const [],
  );
}
