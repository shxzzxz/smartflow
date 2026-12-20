part of 'sf_menu.dart';

class _MenuAnchor extends StatefulWidget {
  const _MenuAnchor({
    required this.trigger,
    required this.items,
    required this.enabled,
    required this.style,
    required this.alignment,
    required this.position,
    required this.offset,
    required this.hapticFeedback,
    required this.onOpenChanged,
    this.matchTriggerWidth = false,
    this.tooltip,
  });

  final SfMenuTriggerBuilder trigger;
  final List<SfMenuItem> items;
  final bool enabled, matchTriggerWidth, hapticFeedback;
  final SfMenuStyle style;
  final SfMenuAlignment alignment;
  final SfMenuPosition position;
  final Offset offset;
  final ValueChanged<bool>? onOpenChanged;
  final String? tooltip;

  bool get interactive => enabled && items.isNotEmpty;

  @override
  State<_MenuAnchor> createState() => _MenuAnchorState();
}

class _MenuAnchorState extends State<_MenuAnchor>
    with TickerProviderStateMixin {
  final _controller = MenuController();
  PageStorageBucket _scrollPositions = PageStorageBucket();
  late final _progress = AnimationController.unbounded(vsync: this);
  late final _opacity = AnimationController(vsync: this);
  bool _open = false;
  int? _branchIndex;
  double _branchTop = 0;

  @override
  void dispose() {
    _progress.dispose();
    _opacity.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_MenuAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_open && !widget.interactive) _controller.close();
    final index = _branchIndex;
    if (index != null &&
        (index >= widget.items.length ||
            index >= oldWidget.items.length ||
            widget.items[index].label != oldWidget.items[index].label ||
            widget.items[index].items.isEmpty)) {
      _branchIndex = null;
    }
  }

  void _toggle() {
    if (_open) {
      _controller.close();
      return;
    }
    if (!widget.interactive) return;
    if (widget.hapticFeedback) HapticFeedback.selectionClick();
    setState(() {
      _open = true;
      _branchIndex = null;
      _scrollPositions = PageStorageBucket();
    });
    // 退场中再次打开时直接从当前画面过渡，避免拆掉浮层再创建。
    if (!_controller.isOpen) _controller.open();
    _opacity.animateTo(
      1,
      duration: _duration(context, AppMotion.menuFade),
      curve: Curves.easeOut,
    );
    _progress.animateTo(
      1,
      duration: _duration(context, AppMotion.menuEnter),
      curve: AppMotion.bottomSpring,
    );
    widget.onOpenChanged?.call(true);
  }

  void _close(VoidCallback hideOverlay) {
    if (!_open) return;
    setState(() => _open = false);
    final duration = _duration(context, AppMotion.durationFast);
    _opacity.animateTo(0, duration: duration, curve: Curves.easeIn);
    // animateTo 被下一次打开打断时，旧的 TickerFuture 不再完成。
    _progress
        .animateTo(0, duration: duration, curve: AppMotion.overlayExit)
        .then((_) {
          if (mounted && !_open) hideOverlay();
        });
    widget.onOpenChanged?.call(false);
  }

  void _back() {
    if (_branchIndex != null) {
      setState(() => _branchIndex = null);
    } else {
      _controller.close();
    }
  }

  void _activate(
    BuildContext rowContext,
    SfMenuItem item,
    int index,
    bool child,
  ) {
    if (!mounted ||
        !_open ||
        !rowContext.mounted ||
        (child && _branchIndex == null)) {
      return;
    }
    if (widget.hapticFeedback) HapticFeedback.selectionClick();
    if (item._branch) {
      final box = rowContext.findRenderObject()! as RenderBox;
      final overlay = Overlay.of(
        rowContext,
        rootOverlay: true,
      ).context.findRenderObject();
      setState(() {
        _branchTop = box.localToGlobal(Offset.zero, ancestor: overlay).dy;
        _branchIndex = _branchIndex == index ? null : index;
      });
      return;
    }
    if (item.closeOnActivate) {
      if (child && widget.items[_branchIndex!]._kind == _Kind.select) {
        _back();
      } else {
        _controller.close();
      }
    }
    item.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    Widget trigger = widget.trigger(
      context,
      _open,
      widget.interactive ? _toggle : null,
    );
    if (widget.tooltip case final tooltip?) {
      trigger = Tooltip(message: tooltip, child: trigger);
    }
    return RawMenuAnchor(
      controller: _controller,
      consumeOutsideTaps: _open,
      useRootOverlay: true,
      onCloseRequested: _close,
      overlayBuilder: _overlay,
      child: Semantics(expanded: _open, child: trigger),
    );
  }

  Widget _overlay(BuildContext context, RawMenuOverlayInfo info) {
    final media = MediaQuery.of(context);
    final safe = EdgeInsets.fromLTRB(
      math.max(media.viewPadding.left, media.viewInsets.left),
      math.max(media.viewPadding.top, media.viewInsets.top),
      math.max(media.viewPadding.right, media.viewInsets.right),
      math.max(media.viewPadding.bottom, media.viewInsets.bottom),
    ).deflateRect(Offset.zero & info.overlaySize).deflate(AppSpacing.space8);
    if (safe.isEmpty) return const SizedBox.shrink();
    final anchor = info.anchorRect;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final width = _panelWidth(
      context,
      widget.items,
      safe.width,
      widget.matchTriggerWidth ? anchor.width : 0,
    );
    final double alignment = switch (widget.alignment) {
      SfMenuAlignment.start => rtl ? 1.0 : 0.0,
      SfMenuAlignment.end => rtl ? 0.0 : 1.0,
      SfMenuAlignment.center => .5,
      SfMenuAlignment.auto
          when (anchor.center.dx - safe.center.dx).abs() < AppSpacing.space8 =>
        .5,
      SfMenuAlignment.auto => anchor.center.dx > safe.center.dx ? 1.0 : 0.0,
    };
    double leftFor(double panelWidth) =>
        (anchor.left +
                (anchor.width - panelWidth) * alignment +
                widget.offset.dx)
            .clamp(safe.left, math.max(safe.left, safe.right - panelWidth))
            .toDouble();
    final left = leftFor(width);
    final branch = _branchIndex == null ? null : widget.items[_branchIndex!];
    final childWidth = branch == null
        ? 0.0
        : _panelWidth(context, branch.items, safe.width, 0);
    final fitsRight =
        left + width + AppSpacing.space6 + childWidth <= safe.right;
    final fitsLeft = left - AppSpacing.space6 - childWidth >= safe.left;
    final cascade = branch != null && (fitsLeft || fitsRight);
    final onRight = fitsRight && (!rtl || !fitsLeft);
    final maxHeight = math.min(
      safe.height,
      widget.style.maxHeight ??
          safe.height * AppComponentTokens.menuMaxHeightFactor,
    );
    final inline = branch != null && !cascade;
    final panelWidth = inline ? math.max(width, childWidth) : width;
    Widget panel(double currentWidth, {required bool side}) => TapRegion(
      groupId: info.tapRegionGroupId,
      onTapOutside: side ? null : (_) => _controller.close(),
      child: _MenuPanel(
        width: currentWidth,
        style: widget.style,
        items: widget.items,
        branch: branch,
        highlight: cascade ? _branchIndex : null,
        inline: inline,
        side: side,
        onBack: _back,
        onActivate: _activate,
      ),
    );
    final duration = _duration(context, AppMotion.durationStandard);
    final sideLeft = onRight
        ? left + width + AppSpacing.space6
        : left - childWidth - AppSpacing.space6;
    final content = Stack(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: panelWidth),
          duration: duration,
          curve: AppMotion.dialogDecelerate,
          builder: (context, currentWidth, _) {
            return CustomSingleChildLayout(
              delegate: _MenuLayout(
                safe: safe,
                anchor: anchor,
                left: leftFor(currentWidth),
                width: currentWidth,
                maxHeight: maxHeight,
                position: widget.position,
                offset: widget.offset.dy,
                progress: _progress,
              ),
              child: panel(currentWidth, side: false),
            );
          },
        ),
        AnimatedSwitcher(
          duration: duration,
          switchInCurve: AppMotion.dialogDecelerate,
          layoutBuilder: _menuStack,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: AnimatedBuilder(
              animation: animation,
              child: child,
              builder: (context, content) => Transform.scale(
                alignment: Alignment.topLeft,
                origin: Offset(onRight ? left + width : left, _branchTop),
                scale: .96 + .04 * animation.value,
                child: content,
              ),
            ),
          ),
          child: !cascade
              ? null
              : CustomSingleChildLayout(
                  key: ValueKey(_branchIndex),
                  delegate: _MenuLayout(
                    safe: safe,
                    anchor: anchor,
                    left: sideLeft,
                    width: childWidth,
                    maxHeight: maxHeight,
                    sideTop: _branchTop - AppSpacing.space6,
                  ),
                  child: panel(childWidth, side: true),
                ),
        ),
      ],
    );
    return PopScope(
      canPop: !_open,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _open) _back();
      },
      child: PageStorage(
        bucket: _scrollPositions,
        child: CallbackShortcuts(
          bindings: {const SingleActivator(LogicalKeyboardKey.escape): _back},
          child: ExcludeFocus(
            excluding: !_open,
            child: ExcludeSemantics(
              excluding: !_open,
              child: IgnorePointer(
                ignoring: !_open,
                child: FadeTransition(
                  opacity: _opacity,
                  child: AnimatedBuilder(
                    animation: _progress,
                    child: content,
                    builder: (context, child) => Transform.scale(
                      alignment: Alignment.topLeft,
                      origin: anchor.center,
                      scale: .92 + .08 * _progress.value,
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 自定义内容可能含 LayoutBuilder。用实际字号测量文案，避免请求其固有尺寸。
  double _panelWidth(
    BuildContext context,
    List<SfMenuItem> items,
    double available,
    double triggerWidth,
  ) {
    final style = widget.style;
    final maxWidth = math.min(
      available,
      style.maxWidth ??
          math.max(triggerWidth, AppComponentTokens.selectionMenuMaxWidth),
    );
    var width = math.max(
      triggerWidth,
      style.minWidth ?? AppComponentTokens.menuMinWidth,
    );
    if (width >= maxWidth) return maxWidth;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    double measure(String text, TextStyle style) {
      painter.text = TextSpan(text: text, style: style);
      painter.layout();
      return painter.width.ceilToDouble();
    }

    final styles = context.appTextStyles;
    final leading = items.any((item) => item.leading != null)
        ? AppSpacing.space32
        : 0.0;
    for (final item in items) {
      if (item.child != null) {
        width = maxWidth;
        break;
      }
      var text = measure(item.label, styles.listTitle);
      if (item.description case final description?) {
        text = math.max(text, measure(description, styles.listSupporting));
      }
      final end = switch (item._kind) {
        _Kind.toggle => SfSwitchSize.small.width + AppSpacing.space12,
        _Kind.choice || _Kind.submenu => AppSpacing.space32,
        _Kind.select =>
          AppSpacing.space32 + measure(item._current!, styles.formValue),
        _ => 0.0,
      };
      width = math.max(
        width,
        AppSpacing.space12 * 3 +
            leading +
            text +
            end +
            (item.trailing == null ? 0 : AppSpacing.space48),
      );
      if (width >= maxWidth) break;
    }
    painter.dispose();
    return math.min(width, maxWidth);
  }
}

/// 用布局后的真实高度处理换行、大字号和动态配置行。
class _MenuLayout extends SingleChildLayoutDelegate {
  _MenuLayout({
    required this.safe,
    required this.anchor,
    required this.left,
    required this.width,
    required this.maxHeight,
    this.position = SfMenuPosition.auto,
    this.offset = 0,
    this.sideTop,
    this.progress,
  }) : super(relayout: progress);
  final Animation<double>? progress;
  final Rect safe, anchor;
  final double left, width, maxHeight, offset;
  final double? sideTop;
  final SfMenuPosition position;
  double get _below => safe.bottom - anchor.bottom - AppSpacing.space6 - offset;
  double get _above => anchor.top - safe.top - AppSpacing.space6 + offset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final space = math.max(_below, _above);
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: sideTop != null || space < AppComponentTokens.controlMinHeight
          ? maxHeight
          : math.min(maxHeight, space),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final height = childSize.height;
    final up = position == SfMenuPosition.above
        ? _above >= height || _above > _below
        : _below < height && _above > _below;
    final dy =
        (up ? 1 : -1) *
        AppComponentTokens.menuEnterOffset *
        (1 - (progress?.value ?? 1));
    final y =
        sideTop ??
        (up
            ? anchor.top - AppSpacing.space6 - height + offset
            : anchor.bottom + AppSpacing.space6 + offset);
    return Offset(
      left,
      (y + dy).clamp(safe.top, math.max(safe.top, safe.bottom - height)),
    );
  }

  @override
  bool shouldRelayout(_MenuLayout oldDelegate) => true;
}
