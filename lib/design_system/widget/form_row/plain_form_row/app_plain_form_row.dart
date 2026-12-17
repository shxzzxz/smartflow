import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/util/app_disabled_opacity.dart';

enum AppPlainRowValueAlignment { start, end }

enum AppPlainFormRowLayout { horizontal, vertical }

class AppPlainFormRow extends StatelessWidget {
  const AppPlainFormRow({
    required this.label,
    required this.child,
    super.key,
    this.onTap,
    this.enabled = true,
    this.requiredIndicator = false,
    this.supportingText,
    this.labelWidth = AppFormTokens.labelWidth,
    this.minHeight = AppFormTokens.rowMinHeight,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.layout = AppPlainFormRowLayout.horizontal,
    this.errorText,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final bool requiredIndicator;
  final String? supportingText;
  final double labelWidth;
  final double minHeight;
  final CrossAxisAlignment crossAxisAlignment;
  final AppPlainFormRowLayout layout;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final message = errorText ?? supportingText;
    final labelWidget = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(child: Text(label, style: context.appTextStyles.formLabel)),
        if (requiredIndicator) ...[
          const SizedBox(width: AppSpacing.space2),
          Text(
            '*',
            style: context.appTextStyles.formLabel.copyWith(
              color: colors.error,
            ),
          ),
        ],
      ],
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: switch (layout) {
            AppPlainFormRowLayout.horizontal => Row(
              crossAxisAlignment: crossAxisAlignment,
              children: [
                SizedBox(width: labelWidth, child: labelWidget),
                Expanded(child: child),
              ],
            ),
            AppPlainFormRowLayout.vertical => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                labelWidget,
                const SizedBox(height: AppSpacing.space8),
                child,
              ],
            ),
          },
        ),
        if (message != null) ...[
          const SizedBox(height: AppSpacing.space2),
          Padding(
            padding: EdgeInsets.only(
              left: layout == AppPlainFormRowLayout.horizontal ? labelWidth : 0,
            ),
            child: Text(
              message,
              style: context.appTextStyles.formSupporting.copyWith(
                color: errorText == null
                    ? colors.onSurfaceVariant
                    : colors.error,
              ),
            ),
          ),
        ],
      ],
    );

    final interactive = onTap == null
        ? content
        : InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(AppRadius.radiusMd),
            child: content,
          );
    if (enabled) return interactive;
    return IgnorePointer(child: AppDisabledOpacity.wrap(context, interactive));
  }
}
