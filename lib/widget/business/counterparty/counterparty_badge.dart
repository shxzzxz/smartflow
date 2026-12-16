import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/display/app_label.dart';

class CounterpartyBadge extends StatelessWidget {
  const CounterpartyBadge({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) => AppLabel(
    label: name,
    size: AppLabelSize.compact,
    variant: AppLabelVariant.outlined,
  );
}
