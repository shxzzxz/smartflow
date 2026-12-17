import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/form/controlled_form_field/app_controlled_form_field.dart';
import 'package:smartflow/design_system/widget/selection/switch/app_switch.dart';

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
