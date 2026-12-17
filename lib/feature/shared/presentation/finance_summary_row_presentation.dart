import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/design_system/design_system.dart';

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
