import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/design_system.dart';

class LoanCalculatorActionButton extends SfIconButton {
  const LoanCalculatorActionButton.compare({
    required super.onPressed,
    super.key,
  }) : super(icon: const Icon(RemixIcons.scales_3_line), tooltip: '比较');

  const LoanCalculatorActionButton.change({required super.onPressed, super.key})
    : super(icon: const Icon(RemixIcons.calendar_check_line), tooltip: '变更');
}
