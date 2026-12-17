import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';

enum AppLabelVariant { subtle, outlined }

enum AppLabelSize { regular, compact }

enum AppLabelTone { neutral, primary }

/// 静态内容标注；选择、删除和状态反馈由对应组件承担。
class AppLabel extends StatelessWidget {
  const AppLabel({
    required this.label,
    super.key,
    this.leading,
    this.variant = AppLabelVariant.subtle,
    this.size = AppLabelSize.regular,
    this.tone = AppLabelTone.neutral,
  });

  final String label;
  final Widget? leading;
  final AppLabelVariant variant;
  final AppLabelSize size;
  final AppLabelTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final compact = size == AppLabelSize.compact;
    final primary = tone == AppLabelTone.primary;
    final color = primary ? colors.primary : colors.onSurfaceVariant;
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.space6 : AppSpacing.space8,
          vertical: compact ? AppSpacing.space2 : AppSpacing.space4,
        ),
        decoration: BoxDecoration(
          color: variant == AppLabelVariant.subtle
              ? primary
                    ? colors.primaryContainer
                    : colors.surfaceContainerHighest
              : Colors.transparent,
          borderRadius: BorderRadius.circular(
            compact ? AppRadius.radiusSm : AppRadius.radiusMd,
          ),
          border: variant == AppLabelVariant.outlined
              ? Border.all(
                  color: primary ? colors.primary : colors.outlineVariant,
                  width: AppComponentTokens.outlineWidth,
                )
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading case final leading?) ...[
              IconTheme.merge(
                data: IconThemeData(
                  color: primary && variant == AppLabelVariant.subtle
                      ? colors.onPrimaryContainer
                      : color,
                  size: compact ? AppSpacing.space12 : AppSpacing.space16,
                ),
                child: leading,
              ),
              const SizedBox(width: AppSpacing.space4),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.appTextStyles.contentLabel.copyWith(
                  color: primary && variant == AppLabelVariant.subtle
                      ? colors.onPrimaryContainer
                      : color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
