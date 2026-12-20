import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/widget/action/button/sf_button.dart';
import 'package:smartflow/design_system/widget/action/button/sf_button_style.dart';
import 'package:smartflow/design_system/token/header.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/widget/menu/sf_menu.dart';

/// 页头单选入口：名称触发锚定菜单，选择与附加动作在执行前关闭菜单。
class AppHeaderSelectButton<T> extends StatelessWidget {
  const AppHeaderSelectButton({
    required this.label,
    required this.tooltip,
    required this.options,
    required this.value,
    required this.onChanged,
    this.actions = const [],
    this.showDropdownIcon = false,
    this.hapticFeedback = true,
    this.maxWidth = AppHeaderTokens.selectorMaxWidth,
    this.textStyle,
    super.key,
  });

  final String label;
  final String tooltip;
  final List<SfSelectOption<T>> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final List<SfMenuItem> actions;
  final bool showDropdownIcon;
  final bool hapticFeedback;
  final double maxWidth;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SfSelectMenu<T>.custom(
      value: value,
      options: options,
      actions: actions,
      hapticFeedback: hapticFeedback,
      onChanged: onChanged,
      alignment: SfMenuAlignment.start,
      tooltip: tooltip,
      triggerBuilder: (context, selected, open, onPressed) => ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SfButton.custom(
          style: SfButtonStyle.borderless(
            colors: SfButtonColors(
              foreground: WidgetStatePropertyAll(
                open ? colors.primary : colors.onSurface,
              ),
            ),
            constraints: const BoxConstraints(
              minHeight: AppHeaderTokens.iconButtonSize,
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                AppHeaderTokens.controlRadius,
              ),
            ),
          ),
          onPressed: onPressed,
          child: showDropdownIcon
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: _label()),
                    const SizedBox(width: AppSpacing.space4),
                    AnimatedRotation(
                      turns: open ? .5 : 0,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : AppMotion.durationStandard,
                      curve: AppMotion.dialogDecelerate,
                      child: const Icon(
                        RemixIcons.arrow_down_s_line,
                        size: AppSpacing.space16,
                      ),
                    ),
                  ],
                )
              : _label(),
        ),
      ),
    );
  }

  Widget _label() => Text(
    label,
    style: textStyle,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
}
