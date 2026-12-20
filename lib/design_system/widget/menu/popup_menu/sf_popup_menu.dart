part of '../sf_menu.dart';

typedef SfMenuTriggerBuilder =
    Widget Function(BuildContext context, bool isOpen, VoidCallback? onPressed);

/// 锚定操作与配置菜单。自定义触发器将 onPressed 接到自身的点击入口。
class SfPopupMenu extends StatelessWidget {
  const SfPopupMenu({
    super.key,
    required this.items,
    required SfMenuTriggerBuilder this.triggerBuilder,
    this.tooltip,
    this.enabled = true,
    this.alignment = SfMenuAlignment.auto,
    this.position = SfMenuPosition.auto,
    this.offset = Offset.zero,
    this.style = const SfMenuStyle(),
    this.onOpenChanged,
    this.hapticFeedback = true,
  }) : icon = null;

  const SfPopupMenu.icon({
    super.key,
    required this.items,
    required Widget this.icon,
    required String this.tooltip,
    this.enabled = true,
    this.alignment = SfMenuAlignment.auto,
    this.position = SfMenuPosition.auto,
    this.offset = Offset.zero,
    this.style = const SfMenuStyle(),
    this.onOpenChanged,
    this.hapticFeedback = true,
  }) : triggerBuilder = null;

  final List<SfMenuItem> items;
  final Widget? icon;
  final String? tooltip;
  final SfMenuTriggerBuilder? triggerBuilder;
  final bool enabled, hapticFeedback;
  final SfMenuAlignment alignment;
  final SfMenuPosition position;
  final Offset offset;
  final SfMenuStyle style;
  final ValueChanged<bool>? onOpenChanged;

  @override
  Widget build(BuildContext context) => _MenuAnchor(
    items: items,
    enabled: enabled,
    style: style,
    alignment: alignment,
    position: position,
    offset: offset,
    onOpenChanged: onOpenChanged,
    hapticFeedback: hapticFeedback,
    tooltip: icon == null ? tooltip : null,
    trigger:
        triggerBuilder ??
        (context, open, onPressed) => SfIconButton(
          icon: icon!,
          tooltip: tooltip!,
          onPressed: onPressed,
          selected: open,
          style: const SfIconButtonStyle.borderless(
            constraints: BoxConstraints.tightFor(
              width: AppHeaderTokens.iconButtonSize,
              height: AppHeaderTokens.iconButtonSize,
            ),
            cornerRadius: AppHeaderTokens.controlRadius,
            iconSize: AppHeaderTokens.iconSize,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
  );
}
