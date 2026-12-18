import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/selection/switch/sf_switch.dart';

/// 设置项的公共行布局。
///
/// 统一标题、说明、最小高度、水平留白与整行点击区域，[child] 只负责
/// 开关、选择值等尾部内容和对应交互。
class AppSettingsRow extends StatelessWidget {
  const AppSettingsRow({
    required this.label,
    required this.child,
    this.description,
    this.onTap,
    this.statesController,
    this.enabled = true,
    super.key,
  });

  final String label;
  final String? description;
  final Widget child;
  final VoidCallback? onTap;
  final WidgetStatesController? statesController;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget dimWhenDisabled(Widget content) => enabled
        ? content
        : Opacity(
            opacity: AppComponentTokens.disabledContentOpacity,
            child: content,
          );
    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppComponentTokens.controlMinHeight,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space16,
          0,
          AppSpacing.space12,
          0,
        ),
        child: Row(
          children: [
            Expanded(
              child: dimWhenDisabled(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: context.appTextStyles.settingsTitle),
                    if (description != null && description!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.space4),
                      Text(
                        description!,
                        style: context.appTextStyles.listSupporting.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.space12),
            // 开关自行呈现禁用状态。
            child is SfSwitch ? child : dimWhenDisabled(child),
          ],
        ),
      ),
    );
    final interactive = onTap == null
        ? content
        : InkWell(
            statesController: statesController,
            enableFeedback: statesController == null,
            onTap: enabled ? onTap : null,
            child: content,
          );
    if (enabled) return interactive;
    return IgnorePointer(child: interactive);
  }
}
