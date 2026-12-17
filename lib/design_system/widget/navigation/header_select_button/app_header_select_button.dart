import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as m show ButtonStyle;
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/widget/action/button/sf_button.dart';
import 'package:smartflow/design_system/widget/action/button/sf_button_style.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/header.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/menu/popup_menu/app_popup_menu_button.dart';
import 'package:smartflow/design_system/widget/menu/select_menu/app_select.dart';

/// 页头单选入口：名称触发锚定菜单，选择与附加动作在执行前关闭菜单。
class AppHeaderSelectButton<T> extends StatefulWidget {
  const AppHeaderSelectButton({
    required this.label,
    required this.tooltip,
    required this.options,
    required this.value,
    required this.onChanged,
    this.actions = const [],
    this.showDropdownIcon = false,
    this.maxWidth = AppHeaderTokens.selectorMaxWidth,
    this.textStyle,
    super.key,
  });

  final String label;
  final String tooltip;
  final List<AppSelectOption<T>> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final List<AppPopupMenuAction> actions;
  final bool showDropdownIcon;
  final double maxWidth;
  final TextStyle? textStyle;

  @override
  State<AppHeaderSelectButton<T>> createState() =>
      _AppHeaderSelectButtonState<T>();
}

class _AppHeaderSelectButtonState<T> extends State<AppHeaderSelectButton<T>> {
  final _menuController = MenuController();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return MenuAnchor(
      controller: _menuController,
      useRootOverlay: true,
      crossAxisUnconstrained: false,
      consumeOutsideTap: true,
      alignmentOffset: const Offset(0, AppSpacing.space4),
      style: const MenuStyle(
        alignment: AlignmentDirectional.bottomStart,
        minimumSize: WidgetStatePropertyAll(
          Size(AppComponentTokens.menuMinWidth, 0),
        ),
        maximumSize: WidgetStatePropertyAll(
          Size(AppComponentTokens.selectionMenuMaxWidth, double.infinity),
        ),
      ),
      menuChildren: [
        for (final option in widget.options)
          MenuItemButton(
            leadingIcon: option.icon == null ? null : Icon(option.icon),
            trailingIcon: option.value == widget.value
                ? Icon(RemixIcons.check_line, color: colors.primary)
                : null,
            style: option.value == widget.value
                ? m.ButtonStyle(
                    backgroundColor: WidgetStatePropertyAll(
                      colors.primary.withValues(
                        alpha: AppComponentTokens.selectedContainerOpacity,
                      ),
                    ),
                  )
                : null,
            onPressed: widget.onChanged == null || !option.enabled
                ? null
                : () {
                    _menuController.close();
                    widget.onChanged!(option.value);
                  },
            child: Semantics(
              selected: option.value == widget.value,
              child: Text(
                option.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.appTextStyles.listTitle,
              ),
            ),
          ),
        if (widget.actions.isNotEmpty) ...[
          const Divider(height: AppSpacing.space16),
          ...widget.actions,
        ],
      ],
      builder: (context, controller, child) => Tooltip(
        message: widget.tooltip,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: widget.maxWidth),
          child: SfButton.custom(
            style: SfButtonStyle.borderless(
              colors: SfButtonColors(
                foreground: WidgetStatePropertyAll(colors.onSurface),
              ),
              constraints: const BoxConstraints(
                minHeight: AppHeaderTokens.iconButtonSize,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space4,
              ),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.standard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  AppHeaderTokens.controlRadius,
                ),
              ),
            ),
            onPressed: widget.onChanged == null
                ? null
                : (controller.isOpen ? controller.close : controller.open),
            child: widget.showDropdownIcon
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: _label()),
                      const SizedBox(width: AppSpacing.space4),
                      const Icon(
                        RemixIcons.arrow_down_s_line,
                        size: AppSpacing.space16,
                      ),
                    ],
                  )
                : _label(),
          ),
        ),
      ),
    );
  }

  Widget _label() => Text(
    widget.label,
    style: widget.textStyle,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
}
