import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/widget/feedback/status_badge/app_status_tone.dart';

export 'package:smartflow/design_system/widget/feedback/status_badge/app_status_tone.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';

enum AppStatusBadgeSize { detail, compact }

@immutable
class AppStatusBadgePresentation {
  const AppStatusBadgePresentation({required this.label, required this.tone});

  final String label;
  final AppStatusTone tone;
}

/// Compact status label shared by detail summaries and list rows.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    required this.presentation,
    this.size = AppStatusBadgeSize.detail,
    super.key,
  });

  final AppStatusBadgePresentation presentation;
  final AppStatusBadgeSize size;

  @override
  Widget build(BuildContext context) {
    final compact = size == AppStatusBadgeSize.compact;
    final color = appStatusToneColor(context, presentation.tone);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.space6 : AppSpacing.space8,
        vertical: AppSpacing.space2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(
          alpha: AppComponentTokens.statusBackgroundOpacity,
        ),
        borderRadius: BorderRadius.circular(
          compact ? AppRadius.radiusMd : AppRadius.radiusFull,
        ),
      ),
      child: Text(
        presentation.label,
        style:
            (compact
                    ? context.appTextStyles.badgeLabel
                    : context.appTextStyles.listSupporting)
                .copyWith(color: color),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
