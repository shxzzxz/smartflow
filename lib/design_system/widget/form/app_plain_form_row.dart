import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/app_disabled_opacity.dart';
import 'package:smartflow/design_system/widget/form/app_form_field.dart';
import 'package:smartflow/design_system/widget/selection/app_switch.dart';

enum AppPlainRowValueAlignment { start, end }

enum AppPlainFormRowLayout { horizontal, vertical }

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

class AppPlainValueRow extends StatelessWidget {
  const AppPlainValueRow({
    required this.label,
    super.key,
    this.value,
    this.child,
    this.onTap,
    this.enabled = true,
    this.valueAlignment = AppPlainRowValueAlignment.end,
    this.valueColor,
    this.labelWidth = AppFormTokens.labelWidth,
    this.minHeight = AppFormTokens.rowMinHeight,
    this.maxLines = 1,
  }) : assert(value != null || child != null);

  final String label;
  final String? value;
  final Widget? child;
  final VoidCallback? onTap;
  final bool enabled;
  final AppPlainRowValueAlignment valueAlignment;
  final Color? valueColor;
  final double labelWidth;
  final double minHeight;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final valueTextAlign = valueAlignment == AppPlainRowValueAlignment.end
        ? TextAlign.right
        : TextAlign.left;
    final valueChild =
        child ??
        AppPlainValueText(
          text: value!,
          textAlign: valueTextAlign,
          color: valueColor,
          maxLines: maxLines,
        );

    return AppPlainFormRow(
      label: label,
      labelWidth: labelWidth,
      minHeight: minHeight,
      enabled: enabled,
      onTap: enabled ? onTap : null,
      child: Align(
        alignment: valueAlignment == AppPlainRowValueAlignment.end
            ? Alignment.centerRight
            : Alignment.centerLeft,
        child: valueChild,
      ),
    );
  }
}

class AppPlainSwitchRow extends StatelessWidget {
  const AppPlainSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
    this.description,
    this.enabled = true,
  });

  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final interactive = enabled && onChanged != null;
    return AppControlledFormField<bool>(
      value: value,
      enabled: interactive,
      onChanged: (nextValue) {
        if (nextValue != null) onChanged?.call(nextValue);
      },
      builder: (context, fieldValue, _, fieldChanged) {
        final description = this.description?.trim();
        final labelStyle = context.appTextStyles.formLabel;
        final descriptionStyle = context.appTextStyles.formSwitchDescription;
        TextStyle styleForState(TextStyle style) {
          if (interactive) return style;
          return style.copyWith(
            color: style.color?.withValues(
              alpha: AppFormTokens.disabledOpacity,
            ),
          );
        }

        return MergeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppFormTokens.rowMinHeight,
            ),
            child: InkWell(
              onTap: interactive
                  ? () => fieldChanged(!(fieldValue ?? value))
                  : null,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: styleForState(labelStyle)),
                        if (description != null && description.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.space4),
                          Text(
                            description,
                            style: styleForState(descriptionStyle),
                          ),
                        ],
                      ],
                    ),
                  ),
                  AppSwitch(
                    value: fieldValue ?? value,
                    onChanged: interactive ? fieldChanged : null,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class AppPlainValueText extends StatelessWidget {
  const AppPlainValueText({
    required this.text,
    super.key,
    this.textAlign = TextAlign.left,
    this.color,
    this.maxLines = 1,
  });

  final String text;
  final TextAlign textAlign;
  final Color? color;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Text(
        text,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: context.appTextStyles.formValue.copyWith(color: color),
      ),
    );
  }
}
