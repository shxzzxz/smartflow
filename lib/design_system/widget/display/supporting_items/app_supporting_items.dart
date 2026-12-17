import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/feedback/status_badge/app_status_tone.dart';

@immutable
class AppSupportingItem {
  const AppSupportingItem(this.text, {this.tone = AppStatusTone.neutral});

  final String text;
  final AppStatusTone tone;
}

/// Wraps compact supporting labels under a primary list title.
class AppSupportingItems extends StatelessWidget {
  const AppSupportingItems({required this.items, super.key});

  final List<AppSupportingItem> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space2,
      children: [
        for (final item in items)
          Text(
            item.text,
            style: context.appTextStyles.listSupporting.copyWith(
              color: appStatusToneColor(context, item.tone),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}
