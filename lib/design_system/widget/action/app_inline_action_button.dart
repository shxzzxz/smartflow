import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/action/app_action_tone.dart';

/// Compact icon-and-label action used inside detail action rows.
class AppInlineActionButton extends StatelessWidget {
  const AppInlineActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.tone = AppActionTone.primary,
    super.key,
  });

  final IconData icon;
  final String label;
  final AppActionTone tone;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: tone == AppActionTone.danger
            ? colors.error
            : colors.primary,
        textStyle: context.appTextStyles.actionLabel,
        minimumSize: Size.zero,
        padding: const EdgeInsets.all(AppSpacing.space6),
        animationDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.durationFast,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space6,
        children: [
          Icon(icon, size: AppSpacing.space20),
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
