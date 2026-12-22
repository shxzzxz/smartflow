part of 'sf_form.dart';

@immutable
class SfFieldStyle {
  const SfFieldStyle({
    this.background,
    this.borderColor,
    this.activeColor,
    this.radius,
    this.textStyle,
    this.hintStyle,
  });
  final Color? background, borderColor, activeColor;
  final double? radius;
  final TextStyle? textStyle, hintStyle;
}

SfFieldVariant _resolveVariant(
  BuildContext context,
  SfFieldVariant variant,
  String? label,
  SfFormLayout? layout,
) {
  if (variant != SfFieldVariant.auto) return variant;
  final scope = _FormScope.of(context);
  final horizontal =
      (layout ?? scope?.section?.layout ?? SfFormLayout.horizontal) ==
      SfFormLayout.horizontal;
  return (scope?.embedded ?? false) || (label != null && horizontal)
      ? SfFieldVariant.plain
      : SfFieldVariant.filled;
}

class _FieldSurface extends StatelessWidget {
  const _FieldSurface({
    required this.variant,
    required this.size,
    required this.style,
    required this.focused,
    required this.child,
    this.error = false,
    this.multiline = false,
    this.pill = false,
    this.onTap,
  });
  final SfFieldVariant variant;
  final SfFieldSize size;
  final SfFieldStyle style;
  final bool focused, error, multiline, pill;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final plain = variant == SfFieldVariant.plain;
    final outlined = variant == SfFieldVariant.outlined;
    final contrast = MediaQuery.highContrastOf(context);
    final accent = error ? colors.error : style.activeColor ?? colors.primary;
    final inSection = _FormScope.of(context)?.section?.variant;
    final onCard =
        inSection == SfFormSectionVariant.filled ||
        inSection == SfFormSectionVariant.outlined;
    final background =
        style.background ??
        switch (variant) {
          SfFieldVariant.outlined => colors.surfaceContainerLowest,
          _ when onCard => Color.alphaBlend(
            colors.onSurface.withValues(
              alpha: AppComponentTokens.subtleOverlayOpacity,
            ),
            colors.surfaceContainerLowest,
          ),
          _ => colors.surfaceContainerLow,
        };
    final border = error || focused
        ? accent
        : style.borderColor ??
              (contrast ? colors.outline : colors.outlineVariant);
    final radius = BorderRadius.circular(
      style.radius ?? (pill ? AppRadius.radiusFull : size.radius),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: _motion(
          context,
          focused ? AppMotion.durationStandard : AppMotion.formExit,
        ),
        curve: AppMotion.dialogDecelerate,
        constraints: BoxConstraints(minHeight: plain ? 0 : size.height),
        padding: plain
            ? EdgeInsets.zero
            : EdgeInsets.symmetric(
                horizontal: size.padding,
                vertical: multiline ? AppSpacing.space10 : 0,
              ),
        decoration: BoxDecoration(
          color: plain
              ? Colors.transparent
              : focused && !contrast
              ? Color.alphaBlend(accent.withValues(alpha: .04), background)
              : background,
          borderRadius: radius,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: !plain && (outlined || contrast || focused || error)
                ? border
                : border.withValues(alpha: 0),
            width: focused || contrast
                ? AppComponentTokens.focusedOutlineWidth
                : AppComponentTokens.outlineWidth,
          ),
        ),
        child: Center(heightFactor: 1, child: child),
      ),
    );
  }
}

InputDecoration _decoration(
  BuildContext context,
  TextStyle style,
  String? hint,
  TextStyle? hintStyle,
) => InputDecoration(
  isDense: true,
  filled: false,
  contentPadding: EdgeInsets.zero,
  hintText: hint,
  hintStyle: style
      .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)
      .merge(hintStyle),
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
);

class _FieldAction extends StatelessWidget {
  const _FieldAction({
    required this.tooltip,
    required this.onPressed,
    this.icon = RemixIcons.close_circle_line,
    this.visible = true,
    this.selected,
    this.selectedIcon,
  });
  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;
  final bool visible;
  final bool? selected;
  final IconData? selectedIcon;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: _motion(context, AppMotion.durationStandard),
    reverseDuration: _motion(context, AppMotion.menuFade),
    switchInCurve: AppMotion.dialogDecelerate,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween(begin: .72, end: 1.0).animate(animation),
        child: child,
      ),
    ),
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.center,
      children: [
        for (final old in previous)
          ExcludeSemantics(child: IgnorePointer(child: old)),
        ?current,
      ],
    ),
    child: !visible
        ? null
        : SizedBox.square(
            dimension: AppFormTokens.fieldActionSize,
            child: SfIconButton(
              tooltip: tooltip,
              icon: Icon(icon),
              selected: selected,
              selectedIcon: selectedIcon == null ? null : Icon(selectedIcon),
              style: const SfIconButtonStyle.borderless(
                size: SfButtonSize.small,
                padding: EdgeInsets.zero,
                iconSize: AppSpacing.space18,
                colors: SfButtonDefaults.neutral,
              ),
              onPressed: onPressed,
            ),
          ),
  );
}

bool _showClear(
  SfClearButtonMode mode,
  bool focused,
  bool editable,
  String text,
) =>
    editable &&
    text.isNotEmpty &&
    (mode == SfClearButtonMode.always ||
        (mode == SfClearButtonMode.focused && focused));

void syncTextControllerText(TextEditingController controller, String text) {
  if (controller.text == text) return;
  controller.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
}

/// 两种输入共享控制器和焦点的所有权。外部替换时及时解除监听。
mixin _EditingState<W extends StatefulWidget> on State<W> {
  TextEditingController? get externalController;
  FocusNode? get externalFocus;
  String get initialText;
  late TextEditingController controller;
  late FocusNode focus;
  TextEditingController? _ownedController;
  FocusNode? _ownedFocus;
  String _lastText = '';

  @override
  void initState() {
    super.initState();
    _attachController(initialText);
    _attachFocus();
  }

  void _attachController(String text) {
    controller =
        externalController ??
        (_ownedController = TextEditingController(text: text));
    _lastText = controller.text;
    controller.addListener(_listen);
  }

  void _attachFocus() {
    focus = externalFocus ?? (_ownedFocus = FocusNode());
    focus.addListener(_refresh);
  }

  @override
  void didUpdateWidget(covariant W oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((externalController ?? _ownedController) != controller) {
      final text = controller.text;
      controller.removeListener(_listen);
      _ownedController?.dispose();
      _ownedController = null;
      _attachController(text);
      syncValue(controller.text);
    }
    if ((externalFocus ?? _ownedFocus) != focus) {
      focus.removeListener(_refresh);
      _ownedFocus?.dispose();
      _ownedFocus = null;
      _attachFocus();
    }
  }

  void focusInput(VoidCallback? onTap) {
    focus.requestFocus();
    onTap?.call();
  }

  void syncValue(String text) {}
  void _listen() {
    if (controller.text == _lastText) return;
    _lastText = controller.text;
    syncValue(_lastText);
    _refresh();
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    controller.removeListener(_listen);
    focus.removeListener(_refresh);
    _ownedController?.dispose();
    _ownedFocus?.dispose();
    super.dispose();
  }
}
