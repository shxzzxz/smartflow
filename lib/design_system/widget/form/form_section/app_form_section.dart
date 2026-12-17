import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/list/section_header/app_section_header.dart';
import 'package:smartflow/design_system/widget/surface/surface/app_surface.dart';

class AppFormSection extends StatelessWidget {
  const AppFormSection({
    required this.children,
    super.key,
    this.title,
    this.trailing,
    this.description,
    this.spacing = AppSpacing.space4,
    this.padding = const EdgeInsets.all(AppSpacing.space16),
    this.border = false,
  });

  final List<Widget> children;
  final String? title;
  final Widget? trailing;
  final String? description;
  final double spacing;
  final EdgeInsetsGeometry padding;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final description = this.description;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          AppSectionHeader(
            title: title,
            subtitle: description,
            trailing: trailing,
          ),
          const SizedBox(height: AppSpacing.space8),
        ] else if (description != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
            child: Text(
              description,
              style: context.appTextStyles.formSupporting,
            ),
          ),
          const SizedBox(height: AppSpacing.space8),
        ],
        AppSurface(
          variant: border
              ? AppSurfaceVariant.outlined
              : AppSurfaceVariant.filled,
          child: Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < children.length; index++) ...[
                  if (index > 0) SizedBox(height: spacing),
                  children[index],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
