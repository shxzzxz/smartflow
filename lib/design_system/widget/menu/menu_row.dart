part of 'sf_menu.dart';

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => Divider(
    indent: AppSpacing.space12,
    endIndent: AppSpacing.space12,
    height: AppSpacing.space12,
    thickness: AppComponentTokens.outlineWidth,
    color: Theme.of(context).colorScheme.onSurface.withValues(
      alpha: AppComponentTokens.strongOverlayOpacity,
    ),
  );
}

class _MenuRow extends StatefulWidget {
  const _MenuRow({
    required this.item,
    required this.style,
    required this.enabled,
    required this.highlighted,
    required this.showLeading,
    this.valueMaxWidth = 0,
    required this.onPressed,
  });
  final SfMenuItem item;
  final SfMenuStyle style;
  final bool enabled, highlighted, showLeading;
  final double valueMaxWidth;
  final ValueChanged<BuildContext> onPressed;

  @override
  State<_MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<_MenuRow> {
  late bool _toggled = widget.item.selected;

  @override
  void didUpdateWidget(_MenuRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item != widget.item) _toggled = widget.item.selected;
  }

  void _activate() {
    if (!mounted) return;
    widget.onPressed(context);
    if (widget.item._kind == _Kind.toggle) {
      setState(() => _toggled = !_toggled);
      widget.item.onChanged!(_toggled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final styles = context.appTextStyles;
    if (item._kind == _Kind.divider) return const _Divider();
    if (item._kind == _Kind.header || item._kind == _Kind.custom) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space12,
          vertical: AppSpacing.space8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space8,
          children: [
            if (item.label.isNotEmpty)
              Semantics(
                header: true,
                child: Text(item.label, style: styles.listSupporting),
              ),
            ?item.child,
          ],
        ),
      );
    }
    final theme = Theme.of(context).colorScheme;
    final colors = widget.style.colors;
    final selected = item._kind == _Kind.choice && item.selected;
    final active = widget.highlighted || selected;
    final accent = colors.selected ?? theme.primary;
    final foreground = active
        ? accent
        : switch (item.tone) {
            SfActionTone.primary => accent,
            SfActionTone.danger => colors.danger ?? theme.error,
            SfActionTone.neutral => colors.foreground ?? theme.onSurface,
          };
    final duration = _duration(context, AppMotion.durationStandard);
    final radius = BorderRadius.circular(
      math.max(0, widget.style.cornerRadius - AppSpacing.space6),
    );
    final shape = RoundedSuperellipseBorder(borderRadius: radius);
    final background =
        colors.selectedBackground ??
        accent.withValues(alpha: AppComponentTokens.selectedContainerOpacity);
    final style = ButtonStyle(
      shape: WidgetStatePropertyAll(shape),
      minimumSize: WidgetStatePropertyAll(
        Size(
          0,
          item.description == null
              ? AppComponentTokens.controlMinHeight
              : AppComponentTokens.menuDescriptionHeight,
        ),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: AppSpacing.space12,
          vertical: AppSpacing.space8,
        ),
      ),
      foregroundColor: WidgetStatePropertyAll(foreground),
      iconColor: WidgetStatePropertyAll(foreground),
      iconSize: const WidgetStatePropertyAll(AppSpacing.space20),
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => foreground.withValues(
          alpha: states.contains(WidgetState.focused)
              ? AppComponentTokens.disabledSelectionOpacity
              : AppComponentTokens.controlOverlayOpacity,
        ),
      ),
      animationDuration: duration,
    );
    return SfPressSurface(
      enabled: widget.enabled,
      scaleEnabled: true,
      followPointer: false,
      pressDepth: .025,
      child: AnimatedContainer(
        duration: duration,
        curve: AppMotion.dialogDecelerate,
        decoration: ShapeDecoration(
          shape: shape,
          color: active ? background : background.withValues(alpha: 0),
        ),
        child: MenuItemButton(
          overflowAxis: Axis.vertical,
          closeOnActivate: false,
          style: style,
          onPressed: widget.enabled ? _activate : null,
          child: Semantics(
            selected: item._kind == _Kind.choice ? selected : null,
            toggled: item._kind == _Kind.toggle ? _toggled : null,
            expanded: item._branch ? widget.highlighted : null,
            child: Row(
              children: [
                if (widget.showLeading) ...[
                  SizedBox.square(
                    dimension: AppSpacing.space20,
                    child: item.leading == null ? null : _dim(item.leading!),
                  ),
                  const SizedBox(width: AppSpacing.space12),
                ],
                Expanded(
                  child: _dim(
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedDefaultTextStyle(
                          style: styles.formValue.copyWith(
                            color: foreground,
                            fontWeight: active
                                ? AppTypography.emphasisWeight
                                : AppTypography.bodyWeight,
                          ),
                          duration: duration,
                          child: Text(item.label),
                        ),
                        if (item.description != null)
                          Text(item.description!, style: styles.listSupporting),
                      ],
                    ),
                  ),
                ),
                if (item.trailing != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacing.space6,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSpacing.space48,
                      ),
                      child: _dim(item.trailing!),
                    ),
                  ),
                if (item._kind == _Kind.choice)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacing.space6,
                    ),
                    child: SizedBox.square(
                      dimension: AppSpacing.space20,
                      child: AnimatedSwitcher(
                        duration: duration,
                        transitionBuilder: _checkTransition,
                        child: selected
                            ? _dim(Icon(RemixIcons.check_line, color: accent))
                            : null,
                      ),
                    ),
                  ),
                if (item._kind == _Kind.toggle) _switch(),
                if (item._current case final current?)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacing.space6,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: widget.valueMaxWidth,
                      ),
                      child: _dim(
                        Text(
                          current,
                          style: styles.formValue.copyWith(
                            color: theme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                if (item._branch)
                  _dim(
                    Icon(
                      Directionality.of(context) == TextDirection.ltr
                          ? RemixIcons.arrow_right_s_line
                          : RemixIcons.arrow_left_s_line,
                      size: AppSpacing.space18,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 整行处理点击、键盘与读屏，开关仅呈现状态。
  Widget _switch() => Padding(
    padding: const EdgeInsetsDirectional.only(start: AppSpacing.space12),
    child: ExcludeSemantics(
      child: ExcludeFocus(
        child: IgnorePointer(
          child: SfSwitch(
            style: const SfSwitchStyle(size: SfSwitchSize.small),
            value: _toggled,
            onChanged: widget.enabled ? (_) {} : null,
          ),
        ),
      ),
    ),
  );

  Widget _dim(Widget child) => widget.enabled
      ? child
      : Opacity(
          opacity: AppComponentTokens.disabledContentOpacity,
          child: child,
        );

  static Widget _checkTransition(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: .65, end: 1.0).animate(animation),
          child: child,
        ),
      );
}
