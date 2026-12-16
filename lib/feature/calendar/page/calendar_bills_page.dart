import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/feature/shared/widget/finance/bill_item_row.dart';
import 'package:smartflow/feature/shared/widget/finance/finance_summary_row.dart';
import '../presentation/calendar_bills_presentation.dart';
import '../view_model/calendar_bills_view_model.dart';

class CalendarDayBillsPage extends ConsumerWidget {
  const CalendarDayBillsPage({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _CalendarBillsPageBody(
      state: ref.watch(calendarDayBillsViewModelProvider(date)),
    );
  }
}

class CalendarMonthBillsPage extends ConsumerWidget {
  const CalendarMonthBillsPage({required this.month, super.key});

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _CalendarBillsPageBody(
      state: ref.watch(calendarMonthBillsViewModelProvider(month)),
    );
  }
}

class _CalendarBillsPageBody extends StatelessWidget {
  const _CalendarBillsPageBody({required this.state});

  final CalendarBillsPageState state;

  @override
  Widget build(BuildContext context) {
    final (title, body) = switch (state) {
      CalendarBillsPageLoading(:final title) => (
        title,
        const Center(child: CircularProgressIndicator()),
      ),
      CalendarBillsPageError(:final title, :final message) => (
        title,
        Center(child: Text(message)),
      ),
      CalendarBillsPageLoaded(:final title, :final emptyMessage, :final rows) =>
        (title, _CalendarBillList(rows: rows, emptyMessage: emptyMessage)),
    };
    return AppScaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(title: title),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _CalendarBillList extends StatelessWidget {
  const _CalendarBillList({required this.rows, required this.emptyMessage});

  final List<CalendarBillRowPresentation> rows;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return Center(child: Text(emptyMessage));
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.space16),
      children: [
        AppSurface(
          child: Column(
            children: [
              for (var index = 0; index < rows.length; index++) ...[
                _CalendarBillRow(row: rows[index]),
                if (index < rows.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CalendarBillRow extends StatelessWidget {
  const _CalendarBillRow({required this.row});

  final CalendarBillRowPresentation row;

  @override
  Widget build(BuildContext context) {
    return switch (row) {
      CalendarBillDueRowPresentation due => _CalendarBillDueRow(row: due),
      CalendarBillSummaryRowPresentation(:final summary) => FinanceSummaryRow(
        presentation: summary,
        onTap: () => context.push('/bills/${summary.id}'),
      ),
    };
  }
}

class _CalendarBillDueRow extends StatelessWidget {
  const _CalendarBillDueRow({required this.row});

  final CalendarBillDueRowPresentation row;

  @override
  Widget build(BuildContext context) {
    return BillItemRow(
      presentation: row.presentation,
      onTap: () => context.push('/bills/${row.billId}'),
    );
  }
}
