import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class TagBadge extends StatelessWidget {
  const TagBadge({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) => SfLabel(
    label: name,
    size: SfLabelSize.small,
    variant: SfLabelVariant.outlined,
  );
}
