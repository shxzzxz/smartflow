import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';

class AppPlainFormSection extends StatelessWidget {
  const AppPlainFormSection({
    required this.children,
    super.key,
    this.spacing = AppSpacing.space4,
  });

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < children.length; index++) ...[
          if (index > 0) SizedBox(height: spacing),
          children[index],
        ],
      ],
    );
  }
}
