import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_tone.dart';

export 'package:smartflow/design_system/widget/feedback/app_status_tone.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class AppStatusBanner extends StatelessWidget {
  const AppStatusBanner({
    required this.message,
    required this.tone,
    this.action,
    super.key,
  });

  final String message;
  final AppStatusTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final color = appStatusToneColor(context, tone);
    final icon = switch (tone) {
      AppStatusTone.success => Icons.check_circle_rounded,
      AppStatusTone.warning => Icons.warning_amber_rounded,
      AppStatusTone.danger => Icons.cancel_rounded,
      AppStatusTone.neutral ||
      AppStatusTone.primary ||
      AppStatusTone.info => Icons.info_rounded,
    };

    return Semantics(
      liveRegion: true,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.durationFast,
        curve: AppMotion.curveDecelerate,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space12,
          vertical: AppSpacing.space8,
        ),
        decoration: BoxDecoration(
          color: color.withValues(
            alpha: AppComponentTokens.statusBackgroundOpacity,
          ),
          borderRadius: BorderRadius.circular(AppRadius.radiusMd),
        ),
        child: Row(
          children: [
            Icon(icon, size: AppSpacing.space18, color: color),
            const SizedBox(width: AppSpacing.space8),
            Expanded(
              child: Text(
                message,
                style: context.appTextStyles.listSupporting.copyWith(
                  color: color,
                ),
              ),
            ),
            if (action case final action?) ...[
              const SizedBox(width: AppSpacing.space8),
              action,
            ],
          ],
        ),
      ),
    );
  }
}
