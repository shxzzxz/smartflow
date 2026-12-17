import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/list/list_divider/app_list_divider.dart';
import 'package:smartflow/design_system/widget/surface/surface/app_surface.dart';

/// Groups row widgets inside one surface with shared inset dividers.
class AppListSection extends StatelessWidget {
  const AppListSection({
    required this.children,
    this.header,
    this.border = false,
    super.key,
  });

  final List<Widget> children;
  final Widget? header;
  final bool border;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header case final header?) ...[
          header,
          const SizedBox(height: AppSpacing.space8),
        ],
        AppSurface(
          variant: border
              ? AppSurfaceVariant.outlined
              : AppSurfaceVariant.filled,
          child: Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                children[index],
                if (index < children.length - 1) const AppListDivider(),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
