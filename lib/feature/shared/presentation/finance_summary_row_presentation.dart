import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/design_system/widget/display/app_supporting_items.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';

class FinanceSummaryRowPresentation {
  const FinanceSummaryRowPresentation({
    required this.id,
    required this.title,
    required this.amount,
    required this.supportingTexts,
    required this.status,
    this.amountLabel,
    this.showChevron = false,
  });

  final String id;
  final String title;
  final Money amount;
  final String? amountLabel;
  final List<AppSupportingItem> supportingTexts;
  final AppStatusBadgePresentation status;
  final bool showChevron;
}
