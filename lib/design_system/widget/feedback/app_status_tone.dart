import 'package:flutter/material.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';

enum AppStatusTone { neutral, primary, info, success, warning, danger }

/// Badge 与 Banner 共用的状态语义，业务状态由 presentation 适配。
Color appStatusToneColor(BuildContext context, AppStatusTone tone) {
  final colors = Theme.of(context).colorScheme;
  final extension = Theme.of(context).extension<AppThemeExtension>();
  return switch (tone) {
    AppStatusTone.neutral => colors.onSurfaceVariant,
    AppStatusTone.primary => colors.primary,
    AppStatusTone.info => extension?.info ?? colors.tertiary,
    AppStatusTone.success => extension?.success ?? colors.tertiary,
    AppStatusTone.warning => extension?.warning ?? colors.secondary,
    AppStatusTone.danger => extension?.danger ?? colors.error,
  };
}
