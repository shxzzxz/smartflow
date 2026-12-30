part of '../sf_list.dart';

enum SfListItemSize {
  small(
    48,
    AppSpacing.space12,
    AppSpacing.space20,
    AppSpacing.space8,
    AppTypography.fontSizeSm,
    AppTypography.fontSizeXs,
  ),
  medium(
    56,
    AppSpacing.space16,
    AppSpacing.space24,
    AppSpacing.space12,
    AppTypography.fontSizeMdLarge,
    AppTypography.fontSizeSmCompact,
  ),
  large(
    64,
    AppSpacing.space20,
    AppSpacing.space28,
    AppSpacing.space12,
    AppTypography.fontSizeLgSmall,
    AppTypography.fontSizeSm,
  );

  const SfListItemSize(
    this.minHeight,
    this._inset,
    this._iconSize,
    this._gap,
    this._titleSize,
    this._descriptionSize,
  );
  final double minHeight, _inset, _iconSize, _gap, _titleSize, _descriptionSize;
}

@immutable
class SfListItemStyle {
  const SfListItemStyle({
    this.padding,
    this.leadingWidth,
    this.titleStyle,
    this.descriptionStyle,
    this.valueStyle,
    this.pressScaleEnabled = true,
  }) : assert(leadingWidth == null || leadingWidth >= 0);

  final EdgeInsetsGeometry? padding;
  final double? leadingWidth;
  final TextStyle? titleStyle, descriptionStyle, valueStyle;
  final bool pressScaleEnabled;
}

class SfListItem extends StatelessWidget {
  const SfListItem({
    super.key,
    required String this.title,
    this.description,
    this.leading,
    this.trailing,
    this.bottom,
    this.value,
    this.size = SfListItemSize.medium,
    this.enabled = true,
    this.selected = false,
    this.onTap,
    this.onLongPress,
    this.style = const SfListItemStyle(),
  }) : child = null,
       _navigation = false,
       _toggleValue = null,
       _onChanged = null;

  const SfListItem.navigation({
    super.key,
    required String this.title,
    this.description,
    this.leading,
    this.trailing,
    this.bottom,
    this.value,
    this.size = SfListItemSize.medium,
    this.enabled = true,
    this.selected = false,
    required this.onTap,
    this.onLongPress,
    this.style = const SfListItemStyle(),
  }) : child = null,
       _navigation = true,
       _toggleValue = null,
       _onChanged = null;

  const SfListItem.toggle({
    super.key,
    required String this.title,
    required bool value,
    required ValueChanged<bool>? onChanged,
    this.description,
    this.leading,
    this.bottom,
    this.size = SfListItemSize.medium,
    this.enabled = true,
    this.style = const SfListItemStyle(),
  }) : child = null,
       value = null,
       trailing = null,
       selected = false,
       onTap = null,
       onLongPress = null,
       _navigation = false,
       _toggleValue = value,
       _onChanged = onChanged;

  const SfListItem.custom({
    super.key,
    required Widget this.child,
    this.leading,
    this.trailing,
    this.bottom,
    this.size = SfListItemSize.medium,
    this.enabled = true,
    this.selected = false,
    this.onTap,
    this.onLongPress,
    this.style = const SfListItemStyle(),
  }) : title = null,
       description = null,
       value = null,
       _navigation = false,
       _toggleValue = null,
       _onChanged = null;

  /// Creates a controlled menu row with a typed selection value.
  static SfListItem select<T>({
    Key? key,
    required String title,
    required T value,
    required List<SfSelectOption<T>> options,
    required ValueChanged<T>? onChanged,
    String? description,
    Widget? leading,
    Widget? bottom,
    SfListItemSize size = SfListItemSize.medium,
    bool enabled = true,
    String placeholder = '请选择',
    String? tooltip,
    SfListItemStyle style = const SfListItemStyle(),
  }) => _SelectListItem<T>(
    key: key,
    title: title,
    currentValue: value,
    options: options,
    onChanged: onChanged,
    description: description,
    leading: leading,
    bottom: bottom,
    size: size,
    enabled: enabled,
    placeholder: placeholder,
    tooltip: tooltip,
    style: style,
  );

  final String? title, description, value;
  final Widget? child, leading, trailing, bottom;
  final SfListItemSize size;
  final bool enabled, selected, _navigation;
  final VoidCallback? onTap, onLongPress;
  final SfListItemStyle style;
  final bool? _toggleValue;
  final ValueChanged<bool>? _onChanged;

  EdgeInsetsGeometry get _padding =>
      style.padding ??
      EdgeInsets.symmetric(
        horizontal: size._inset,
        vertical: size == SfListItemSize.small ? 0 : AppSpacing.space4,
      );
  double get _leadingWidth => style.leadingWidth ?? size._iconSize;
  double _titleInset(TextDirection direction) {
    final padding = _padding.resolve(direction);
    return (direction == TextDirection.ltr ? padding.left : padding.right) +
        (leading == null ? 0 : _leadingWidth + size._gap);
  }

  @override
  Widget build(BuildContext context) {
    if (_toggleValue case final toggle?) {
      final active = enabled && _onChanged != null;
      return SwitchRowInteraction(
        value: toggle,
        onChanged: active ? _onChanged : null,
        builder: (control, states, tap) => _row(
          context,
          active: active,
          control: control,
          states: states,
          tap: tap,
          handlesDisabledAppearance: true,
        ),
      );
    }
    return _row(context, active: enabled, tap: onTap);
  }

  Widget _row(
    BuildContext context, {
    required bool active,
    VoidCallback? tap,
    Widget? control,
    WidgetStatesController? states,
    String? valueLabel,
    bool menuOpen = false,
    bool menuIndicator = false,
    bool handlesDisabledAppearance = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    final styles = context.appTextStyles;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final iconStyle = IconThemeData(
      size: size._iconSize,
      color: colors.onSurfaceVariant,
    );
    final shape =
        _ListRowPosition.of(context) ??
        BorderRadius.circular(AppRadius.radiusLg);
    final titleStyle = styles.listTitle
        .copyWith(
          color: selected ? colors.primary : colors.onSurface,
          fontSize: size._titleSize,
          fontWeight: AppTypography.emphasisWeight,
        )
        .merge(style.titleStyle);
    final descriptionStyle = styles.listSupporting.copyWith(
      color: colors.onSurfaceVariant,
      fontSize: size._descriptionSize,
    );
    Widget dim(Widget content) => active
        ? content
        : Opacity(
            opacity: AppComponentTokens.disabledContentOpacity,
            child: content,
          );
    final label = valueLabel ?? value;
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: size.minHeight),
      child: Padding(
        padding: _padding,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final rtl = Directionality.of(context) == TextDirection.rtl;
            final end = control ?? trailing;
            final indicator = menuIndicator
                ? AnimatedRotation(
                    turns: menuOpen ? .5 : 0,
                    duration: reduce
                        ? Duration.zero
                        : AppMotion.durationStandard,
                    curve: AppMotion.dialogDecelerate,
                    child: const Icon(RemixIcons.arrow_down_s_line),
                  )
                : _navigation
                ? Icon(
                    rtl
                        ? RemixIcons.arrow_left_s_line
                        : RemixIcons.arrow_right_s_line,
                  )
                : null;
            final valueText = label == null
                ? null
                : Text(
                    label,
                    key: ValueKey(label),
                    style: descriptionStyle.merge(style.valueStyle),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  );
            final endContents = <Widget>[
              if (label != null)
                Flexible(
                  child: Semantics(
                    label: label,
                    excludeSemantics: true,
                    child: reduce
                        ? valueText!
                        : AnimatedSwitcher(
                            duration: AppMotion.durationFast,
                            switchInCurve: AppMotion.curveDecelerate,
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween(
                                      begin: const Offset(0, .14),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                ),
                            child: valueText,
                          ),
                  ),
                ),
              if (end != null) Flexible(child: end),
              ?indicator,
            ];
            final row = Row(
              spacing: size._gap,
              children: [
                if (leading case final leading?)
                  dim(
                    SizedBox(
                      width: _leadingWidth,
                      child: IconTheme.merge(data: iconStyle, child: leading),
                    ),
                  ),
                Expanded(
                  child: dim(
                    child ??
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.space2,
                          children: [
                            AnimatedDefaultTextStyle(
                              duration: reduce
                                  ? Duration.zero
                                  : AppMotion.durationStandard,
                              curve: AppMotion.curveDecelerate,
                              style: titleStyle,
                              child: Text(title!),
                            ),
                            if (description case final description?
                                when description.isNotEmpty)
                              Text(
                                description,
                                style: descriptionStyle.merge(
                                  style.descriptionStyle,
                                ),
                              ),
                          ],
                        ),
                  ),
                ),
                if (endContents.isNotEmpty)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.min(
                        constraints.maxWidth,
                        math.max(
                          size._iconSize * 2,
                          constraints.maxWidth *
                              AppListTokens.trailingWidthFactor,
                        ),
                      ),
                    ),
                    child: IconTheme.merge(
                      data: iconStyle.copyWith(size: AppSpacing.space20),
                      child: handlesDisabledAppearance
                          ? end!
                          : dim(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: AppSpacing.space4,
                                children: endContents,
                              ),
                            ),
                    ),
                  ),
              ],
            );
            if (bottom case final bottom?) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.space4,
                children: [
                  row,
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: leading == null ? 0 : _leadingWidth + size._gap,
                    ),
                    child: dim(bottom),
                  ),
                ],
              );
            }
            return row;
          },
        ),
      ),
    );
    return _ListItemInteraction(
      enabled: active,
      selected: selected,
      menuOpen: menuOpen,
      shape: shape,
      scale: style.pressScaleEnabled,
      states: states,
      tap: tap,
      longPress: onLongPress,
      child: content,
    );
  }
}

class _SelectListItem<T> extends SfListItem {
  const _SelectListItem({
    super.key,
    required super.title,
    required this.currentValue,
    required this.options,
    required this.onChanged,
    super.description,
    super.leading,
    super.bottom,
    super.size,
    super.enabled,
    required this.placeholder,
    this.tooltip,
    super.style,
  });

  final T currentValue;
  final List<SfSelectOption<T>> options;
  final ValueChanged<T>? onChanged;
  final String placeholder;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final active =
        enabled && options.any((option) => option.enabled) && onChanged != null;
    return SfSelectMenu<T>.custom(
      value: currentValue,
      options: options,
      onChanged: onChanged,
      enabled: active,
      tooltip: tooltip ?? '选择$title',
      alignment: SfMenuAlignment.end,
      triggerBuilder: (context, option, open, press) => _row(
        context,
        active: active,
        tap: press,
        valueLabel: option?.label ?? placeholder,
        menuOpen: open,
        menuIndicator: true,
      ),
    );
  }
}

class _ListItemInteraction extends StatefulWidget {
  const _ListItemInteraction({
    required this.enabled,
    required this.selected,
    required this.menuOpen,
    required this.shape,
    required this.scale,
    this.states,
    this.tap,
    this.longPress,
    required this.child,
  });

  final bool enabled, selected, menuOpen, scale;
  final BorderRadiusGeometry shape;
  final WidgetStatesController? states;
  final VoidCallback? tap, longPress;
  final Widget child;

  @override
  State<_ListItemInteraction> createState() => _ListItemInteractionState();
}

class _ListItemInteractionState extends State<_ListItemInteraction> {
  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final contrast = MediaQuery.highContrastOf(context);
    final states = widget.states ?? _states;
    final interactive =
        widget.enabled && (widget.tap != null || widget.longPress != null);
    final content = ValueListenableBuilder(
      valueListenable: states,
      child: widget.child,
      builder: (context, value, child) {
        final pressed = interactive && value.contains(WidgetState.pressed);
        final focused = interactive && value.contains(WidgetState.focused);
        final hovered = interactive && value.contains(WidgetState.hovered);
        final background = widget.selected || widget.menuOpen
            ? colors.primary.withValues(
                alpha: AppComponentTokens.selectedContainerOpacity,
              )
            : Colors.transparent;
        final overlay = colors.onSurface.withValues(
          alpha: pressed
              ? AppComponentTokens.controlOverlayOpacity
              : AppComponentTokens.controlOverlayOpacity / 2,
        );
        return AnimatedContainer(
          duration: reduce
              ? Duration.zero
              : pressed
              ? AppMotion.formPress
              : widget.selected || widget.menuOpen
              ? AppMotion.durationStandard
              : AppMotion.formExit,
          curve: pressed ? AppMotion.listPress : AppMotion.curveDecelerate,
          decoration: BoxDecoration(
            color: pressed || hovered
                ? Color.alphaBlend(overlay, background)
                : background,
            borderRadius: widget.shape,
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: widget.shape,
            border: (focused || (contrast && widget.selected))
                ? Border.all(
                    color: colors.primary,
                    width: AppComponentTokens.outlineWidth,
                  )
                : Border.all(
                    color: Colors.transparent,
                    width: AppComponentTokens.outlineWidth,
                  ),
          ),
          child: AppMotionBuilder<double>(
            duration: reduce
                ? Duration.zero
                : pressed
                ? AppMotion.formPress
                : AppMotion.formExit,
            curve: pressed ? AppMotion.listPress : AppMotion.listRelease,
            tween: Tween(
              end: pressed && widget.scale && !reduce
                  ? AppListTokens.pressedScale
                  : 1,
            ),
            builder: (_, scale, child) => Transform.scale(
              scale: scale,
              transformHitTests: false,
              child: child,
            ),
            child: child,
          ),
        );
      },
    );
    final row = interactive
        ? Material(
            type: MaterialType.transparency,
            child: InkWell(
              statesController: states,
              customBorder: RoundedRectangleBorder(borderRadius: widget.shape),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              splashFactory: NoSplash.splashFactory,
              enableFeedback: widget.states == null && !widget.menuOpen,
              onTap: widget.tap,
              onLongPress: widget.longPress,
              child: content,
            ),
          )
        : content;
    return Semantics(
      selected: widget.selected ? true : null,
      enabled: widget.enabled ? null : false,
      child: widget.enabled
          ? row
          : ExcludeFocus(child: IgnorePointer(child: row)),
    );
  }
}
