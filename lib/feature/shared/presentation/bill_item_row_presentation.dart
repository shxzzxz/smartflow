import 'package:flutter/widgets.dart';

import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/design_system/design_system.dart';

class BillItemRowPresentation {
  const BillItemRowPresentation({
    required this.id,
    required this.leadingIcon,
    required this.title,
    required this.supportingTexts,
    required this.amount,
    required this.status,
    this.showChevron = false,
  });

  final String id;
  final IconData leadingIcon;
  final String title;
  final List<AppSupportingItem> supportingTexts;
  final Money amount;
  final AppStatusBadgePresentation status;
  final bool showChevron;
}
