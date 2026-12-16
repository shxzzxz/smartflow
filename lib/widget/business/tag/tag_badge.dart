import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/display/app_label.dart';

class TagBadge extends StatelessWidget {
  const TagBadge({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) => AppLabel(
    label: name,
    size: AppLabelSize.compact,
    variant: AppLabelVariant.outlined,
  );
}
