import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/navigation/page_header/app_page_header.dart';
import 'package:smartflow/design_system/widget/menu/select_menu/app_select.dart';
import 'package:smartflow/design_system/widget/selection/switch/sf_switch.dart';

sealed class AppPopupMenuEntry {}

/// 执行一次命令的菜单项。激活后关闭菜单。
class AppPopupMenuAction extends StatelessWidget implements AppPopupMenuEntry {
  const AppPopupMenuAction({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return MenuItemButton(
      leadingIcon: icon == null ? null : Icon(icon),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

/// 受控单选配置项。激活后保持菜单打开。
class AppPopupMenuChoice extends StatelessWidget implements AppPopupMenuEntry {
  const AppPopupMenuChoice({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return MenuItemButton(
      closeOnActivate: false,
      leadingIcon: icon == null ? null : Icon(icon),
      trailingIcon: selected
          ? Icon(
              RemixIcons.check_line,
              size: AppSpacing.space20,
              color: colors.primary,
            )
          : null,
      onPressed: onPressed,
      child: Semantics(selected: selected, child: Text(label)),
    );
  }
}

/// 菜单中的复合配置控件。内部交互不会关闭菜单。
class AppPopupMenuControl extends StatelessWidget implements AppPopupMenuEntry {
  const AppPopupMenuControl({
    required this.label,
    required this.child,
    super.key,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space12,
          vertical: AppSpacing.space8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.space8),
            child,
          ],
        ),
      ),
    );
  }
}

/// 弹出菜单中的整行 Select。选择后外层配置菜单保持打开。
class AppPopupMenuSelect<T> extends StatelessWidget
    implements AppPopupMenuEntry {
  const AppPopupMenuSelect({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    super.key,
  });

  final String label;
  final T value;
  final List<AppSelectOption<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppSelectMenu<T>(
      value: value,
      options: options,
      onChanged: onChanged,
      tooltip: '选择$label',
      behavior: AppSelectMenuBehavior.nested,
      triggerBuilder: (context, selected) => SizedBox(
        height: AppComponentTokens.controlMinHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space12),
          child: Row(
            children: [
              Expanded(child: Text(label)),
              const SizedBox(width: AppSpacing.space12),
              Text(
                selected.label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSpacing.space4),
              Icon(
                RemixIcons.arrow_right_s_line,
                size: AppSpacing.space20,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 布尔配置项。点击整行切换值，菜单保持打开。
class AppPopupMenuToggle extends StatefulWidget implements AppPopupMenuEntry {
  const AppPopupMenuToggle({
    required this.label,
    required this.value,
    required this.onChanged,
    this.icon,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final IconData? icon;

  @override
  State<AppPopupMenuToggle> createState() => _AppPopupMenuToggleState();
}

class _AppPopupMenuToggleState extends State<AppPopupMenuToggle> {
  late bool _value = widget.value;

  @override
  void didUpdateWidget(covariant AppPopupMenuToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_value != widget.value) {
      _value = widget.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MenuItemButton(
      closeOnActivate: false,
      leadingIcon: widget.icon == null ? null : Icon(widget.icon),
      trailingIcon: ExcludeSemantics(
        child: ExcludeFocus(
          child: IgnorePointer(
            child: SfSwitch(
              style: const SfSwitchStyle(size: SfSwitchSize.small),
              value: _value,
              onChanged: widget.onChanged == null ? null : (_) {},
            ),
          ),
        ),
      ),
      onPressed: widget.onChanged == null
          ? null
          : () {
              setState(() => _value = !_value);
              widget.onChanged!(_value);
            },
      child: Semantics(toggled: _value, child: Text(widget.label)),
    );
  }
}

/// 紧凑图标触发的弹出菜单。
/// 动作项激活后关闭菜单，配置项在原位更新并保持菜单打开。
class AppPopupMenuButton extends StatelessWidget {
  const AppPopupMenuButton({
    required this.tooltip,
    required this.icon,
    required this.items,
    super.key,
  });

  final List<AppPopupMenuEntry> items;
  final String tooltip;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      style: const MenuStyle(
        minimumSize: WidgetStatePropertyAll(
          Size(AppComponentTokens.menuMinWidth, 0),
        ),
      ),
      menuChildren: items.cast<Widget>(),
      builder: (context, controller, child) {
        return AppHeaderIconButton(
          tooltip: tooltip,
          onPressed: controller.isOpen ? controller.close : controller.open,
          icon: icon,
        );
      },
    );
  }
}
