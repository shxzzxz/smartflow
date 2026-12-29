part of '../sf_menu.dart';

enum SfSelectMenuVariant { filled, outlined, plain }

typedef SfSelectTriggerBuilder<T> =
    Widget Function(
      BuildContext context,
      SfSelectOption<T>? selectedOption,
      bool isOpen,
      VoidCallback? onPressed,
    );

/// 受控单选。选中值可以为 null，找不到对应选项时才显示占位文字。
class SfSelectMenu<T> extends StatelessWidget {
  const SfSelectMenu({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.actions = const [],
    this.enabled = true,
    this.placeholder = '请选择',
    this.tooltip,
    this.variant = SfSelectMenuVariant.filled,
    this.size = SfButtonSize.medium,
    this.leading,
    this.showSelectedLeading = false,
    this.showIndicator = true,
    this.expanded = false,
    this.matchTriggerWidth = false,
    this.alignment = SfMenuAlignment.auto,
    this.position = SfMenuPosition.auto,
    this.offset = Offset.zero,
    this.style = const SfMenuStyle(),
    this.onOpenChanged,
    this.hapticFeedback = true,
  }) : triggerBuilder = null;

  const SfSelectMenu.custom({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    required SfSelectTriggerBuilder<T> this.triggerBuilder,
    this.actions = const [],
    this.enabled = true,
    this.tooltip,
    this.matchTriggerWidth = false,
    this.alignment = SfMenuAlignment.auto,
    this.position = SfMenuPosition.auto,
    this.offset = Offset.zero,
    this.style = const SfMenuStyle(),
    this.onOpenChanged,
    this.hapticFeedback = true,
  }) : variant = SfSelectMenuVariant.filled,
       size = SfButtonSize.medium,
       leading = null,
       placeholder = '请选择',
       showSelectedLeading = false,
       showIndicator = true,
       expanded = false;

  /// 顶栏和窄屏分段控件共用的紧凑文字入口。
  factory SfSelectMenu.navigation({
    Key? key,
    required String label,
    required String tooltip,
    required List<SfSelectOption<T>> options,
    required T value,
    required ValueChanged<T>? onChanged,
    List<SfMenuItem> actions = const [],
    bool showDropdownIcon = false,
    bool hapticFeedback = true,
    double maxWidth = AppHeaderTokens.selectorMaxWidth,
    TextStyle? textStyle,
  }) {
    return SfSelectMenu<T>.custom(
      key: key,
      value: value,
      options: options,
      actions: actions,
      hapticFeedback: hapticFeedback,
      onChanged: onChanged,
      alignment: SfMenuAlignment.start,
      tooltip: tooltip,
      triggerBuilder: (context, selected, open, onPressed) {
        final colors = Theme.of(context).colorScheme;
        final text = Text(
          label,
          style: textStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
        return ConstrainedBox(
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
            onPressed: onPressed,
            child: showDropdownIcon
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: text),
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
                : text,
          ),
        );
      },
    );
  }

  final List<SfSelectOption<T>> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final List<SfMenuItem> actions;
  final bool enabled,
      showSelectedLeading,
      showIndicator,
      expanded,
      matchTriggerWidth,
      hapticFeedback;
  final String placeholder;
  final String? tooltip;
  final SfSelectMenuVariant variant;
  final SfButtonSize size;
  final Widget? leading;
  final SfSelectTriggerBuilder<T>? triggerBuilder;
  final SfMenuAlignment alignment;
  final SfMenuPosition position;
  final Offset offset;
  final SfMenuStyle style;
  final ValueChanged<bool>? onOpenChanged;

  @override
  Widget build(BuildContext context) {
    final selected = options
        .where((option) => option.value == value)
        .firstOrNull;
    return _MenuAnchor(
      enabled: enabled && onChanged != null,
      items: [
        ..._choices(options, value, onChanged),
        if (options.isNotEmpty && actions.isNotEmpty)
          const SfMenuItem.divider(),
        ...actions,
      ],
      tooltip: tooltip,
      style: style,
      alignment: alignment,
      position: position,
      offset: offset,
      matchTriggerWidth: matchTriggerWidth,
      onOpenChanged: onOpenChanged,
      hapticFeedback: hapticFeedback,
      trigger: (context, open, onPressed) =>
          (triggerBuilder ?? _button)(context, selected, open, onPressed),
    );
  }

  Widget _button(
    BuildContext context,
    SfSelectOption<T>? selected,
    bool open,
    VoidCallback? onPressed,
  ) {
    final duration = _duration(context, AppMotion.durationStandard);
    final button = SfButton.custom(
      onPressed: onPressed,
      style: SfButtonStyle(
        size: size,
        preset: switch (variant) {
          SfSelectMenuVariant.filled => SfButtonPreset.secondary,
          SfSelectMenuVariant.outlined => SfButtonPreset.outlined,
          SfSelectMenuVariant.plain => SfButtonPreset.borderless,
        },
        colors: open ? null : SfButtonDefaults.neutral,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: size.spacing,
        children: [
          ?(leading ?? (showSelectedLeading ? selected?.leading : null)),
          Flexible(
            child: AnimatedSwitcher(
              duration: duration,
              transitionBuilder: _labelTransition,
              child: Text(
                selected?.label ?? placeholder,
                key: ValueKey(selected?.label ?? placeholder),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (showIndicator)
            AnimatedRotation(
              turns: open ? .5 : 0,
              duration: duration,
              curve: AppMotion.dialogDecelerate,
              child: const Icon(RemixIcons.arrow_down_s_line),
            ),
        ],
      ),
    );
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }

  static Widget _labelTransition(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .14),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      );
}
