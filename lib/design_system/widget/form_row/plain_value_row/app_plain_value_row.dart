import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/widget/form_row/plain_form_row/app_plain_form_row.dart';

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
