import 'package:flutter/material.dart';
import '../../theme/app_theme_extension.dart';

enum SfStatusTone { neutral, primary, info, success, warning, danger }

Color sfStatusToneColor(BuildContext context, SfStatusTone tone) {
  final colors = Theme.of(context).colorScheme;
  final extension = Theme.of(context).extension<AppThemeExtension>();
  return switch (tone) {
    SfStatusTone.neutral => colors.onSurfaceVariant,
    SfStatusTone.primary => colors.primary,
    SfStatusTone.info => extension?.info ?? colors.tertiary,
    SfStatusTone.success => extension?.success ?? colors.tertiary,
    SfStatusTone.warning => extension?.warning ?? colors.secondary,
    SfStatusTone.danger => extension?.danger ?? colors.error,
  };
}

IconData statusIcon(SfStatusTone tone) => switch (tone) {
  SfStatusTone.success => Icons.check_circle_rounded,
  SfStatusTone.warning => Icons.warning_amber_rounded,
  SfStatusTone.danger => Icons.error_rounded,
  _ => Icons.info_rounded,
};

Color contrastingInk(Color fill) =>
    fill.computeLuminance() > .179 ? Colors.black : Colors.white;
