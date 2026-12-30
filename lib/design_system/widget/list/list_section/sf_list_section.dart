part of '../sf_list.dart';

enum SfListSectionVariant { filled, outlined, plain }

enum SfListDividerMode { none, full, inset, aligned }

@immutable
class SfListSectionStyle {
  const SfListSectionStyle({
    this.material = SfSurfaceFinish.auto,
    this.materialBackdrop = true,
    this.radius = AppRadius.radius2xl,
    this.background,
    this.borderColor,
    this.dividerColor,
  }) : assert(radius >= 0);

  final SfSurfaceFinish material;
  final bool materialBackdrop;
  final double radius;
  final Color? background, borderColor, dividerColor;
}

class SfListSection extends StatelessWidget {
  const SfListSection({
    super.key,
    required this.children,
    this.title,
    this.description,
    this.trailing,
    this.header,
    this.variant = SfListSectionVariant.filled,
    this.divider = SfListDividerMode.aligned,
    this.spacing = 0,
    this.padding = EdgeInsets.zero,
    this.style = const SfListSectionStyle(),
  }) : expanded = true,
       onExpandedChanged = null,
       assert(spacing >= 0),
       assert(
         header == null ||
             (title == null && description == null && trailing == null),
       ),
       assert(title != null || (description == null && trailing == null));

  const SfListSection.expandable({
    super.key,
    required this.children,
    required this.expanded,
    required ValueChanged<bool> this.onExpandedChanged,
    this.title,
    this.description,
    this.trailing,
    this.header,
    this.variant = SfListSectionVariant.filled,
    this.divider = SfListDividerMode.aligned,
    this.spacing = 0,
    this.padding = EdgeInsets.zero,
    this.style = const SfListSectionStyle(),
  }) : assert(spacing >= 0),
       assert((header == null) != (title == null)),
       assert(header == null || (description == null && trailing == null));

  final List<Widget> children;
  final String? title, description;
  final Widget? trailing;

  /// Replaces the standard title. Expandable sections provide the tap and arrow.
  final Widget? header;
  final SfListSectionVariant variant;
  final SfListDividerMode divider;
  final double spacing;
  final EdgeInsetsGeometry padding;
  final SfListSectionStyle style;
  final bool expanded;
  final ValueChanged<bool>? onExpandedChanged;

  bool get _expandable => onExpandedChanged != null;
  double get _radius =>
      variant == SfListSectionVariant.plain ? 0 : style.radius;

  SfListItem? _item(Widget row) {
    final content = row is SfSwipeAction ? row.child : row;
    return content is SfListItem ? content : null;
  }

  Widget _divider(BuildContext context, SfListItem? above, SfListItem? below) {
    final full = divider == SfListDividerMode.full;
    final aligned = divider == SfListDividerMode.aligned;
    final hidden = above?.selected == true || below?.selected == true;
    return SfListDivider(
      indent: full
          ? 0
          : aligned && above != null
          ? above._titleInset(Directionality.of(context))
          : AppSpacing.space16,
      endIndent: full ? 0 : AppSpacing.space16,
      color: hidden ? Colors.transparent : style.dividerColor,
    );
  }

  Widget _rows(BuildContext context) {
    final edge = Radius.circular(_radius);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0 || _expandable) ...[
            if (divider != SfListDividerMode.none)
              _divider(
                context,
                i > 0 ? _item(children[i - 1]) : null,
                _item(children[i]),
              ),
            if (spacing > 0) SizedBox(height: spacing),
          ],
          _ListRowPosition(
            key: switch (children[i].key) {
              final LocalKey key => _ListRowKey(key),
              _ => null,
            },
            radius: BorderRadius.vertical(
              top: i == 0 && !_expandable ? edge : Radius.zero,
              bottom: i == children.length - 1 ? edge : Radius.zero,
            ),
            child: children[i],
          ),
        ],
      ],
    );
  }

  Widget _expandableHeader(BuildContext context, Widget heading) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      expanded: expanded,
      child: InkWell(
        onTap: () => onExpandedChanged!(!expanded),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.space48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space16,
              vertical: AppSpacing.space4,
            ),
            child: Row(
              spacing: AppSpacing.space4,
              children: [
                Expanded(child: heading),
                Tooltip(
                  message: expanded ? '收起分组' : '展开分组',
                  child: AppMotionBuilder<double>(
                    duration: reduce ? Duration.zero : AppMotion.listArrow,
                    tween: Tween(
                      end: expanded
                          ? 0
                          : rtl
                          ? .25
                          : -.25,
                    ),
                    curve: AppMotion.dialogDecelerate,
                    builder: (_, turns, child) => Transform.rotate(
                      angle: turns * 2 * math.pi,
                      child: child,
                    ),
                    child: Icon(
                      RemixIcons.arrow_down_s_line,
                      size: AppSpacing.space20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, Widget? heading) {
    final rows = Padding(padding: padding, child: _rows(context));
    if (!_expandable) return rows;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _expandableHeader(context, heading!),
        _ListSectionExpansion(expanded: expanded, child: rows),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final heading =
        header ??
        (title == null
            ? null
            : SfSectionHeader(
                title: title!,
                description: description,
                trailing: trailing,
                style: SfSectionHeaderStyle(
                  padding: _expandable ? EdgeInsets.zero : null,
                ),
              ));
    final colors = Theme.of(context).colorScheme;
    final filled = variant == SfListSectionVariant.filled;
    final contrast = MediaQuery.highContrastOf(context);
    Widget surface = Material(
      type: MaterialType.transparency,
      child: _body(context, heading),
    );
    if (variant != SfListSectionVariant.plain) {
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_radius),
      );
      final finish = style.material.resolve(
        context,
        automatic: filled ? SfSurfaceFinish.soft : SfSurfaceFinish.flat,
      );
      surface = DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          shadows: filled && !contrast
              ? [
                  BoxShadow(
                    color: colors.shadow.withValues(
                      alpha: AppElevation.surfaceShadowOpacity,
                    ),
                    blurRadius: AppElevation.surfaceShadowBlur,
                    offset: AppElevation.surfaceShadowOffset,
                  ),
                ]
              : null,
        ),
        child: SfSurfaceLayer(
          shape: shape,
          material: finish,
          backdrop: style.materialBackdrop,
          color: style.background ?? colors.surfaceContainerLowest,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: ShapeDecoration(
              shape: shape.copyWith(
                side: filled && !contrast
                    ? BorderSide.none
                    : BorderSide(
                        color:
                            style.borderColor ??
                            (contrast ? colors.outline : colors.outlineVariant),
                      ),
              ),
            ),
            child: surface,
          ),
        ),
      );
    }
    if (_expandable || heading == null) return surface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space8,
      children: [heading, surface],
    );
  }
}

class _ListSectionExpansion extends StatefulWidget {
  const _ListSectionExpansion({required this.expanded, required this.child});

  final bool expanded;
  final Widget child;

  @override
  State<_ListSectionExpansion> createState() => _ListSectionExpansionState();
}

class _ListSectionExpansionState extends State<_ListSectionExpansion>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    value: widget.expanded ? 1 : 0,
    duration: AppMotion.listExpand,
    reverseDuration: AppMotion.listCollapse,
  );
  late final _progress = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.dialogDecelerate,
    reverseCurve: const FlippedCurve(AppMotion.overlayExit),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.expanded ? 1 : 0;
    }
  }

  @override
  void didUpdateWidget(_ListSectionExpansion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expanded == oldWidget.expanded) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.expanded ? 1 : 0;
    } else if (widget.expanded) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    builder: (context, child) => Offstage(
      offstage: _controller.isDismissed,
      child: TickerMode(
        enabled: !_controller.isDismissed,
        child: ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: _progress.value,
            child: ExcludeFocus(
              excluding: !widget.expanded,
              child: ExcludeSemantics(
                excluding: !widget.expanded,
                child: IgnorePointer(
                  ignoring: !widget.expanded,
                  child: Opacity(opacity: _progress.value, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    child: widget.child,
  );
}

class _ListRowKey extends ValueKey<LocalKey> {
  const _ListRowKey(super.value);
}

/// Propagates the clipped corners through wrappers such as swipe and menu anchors.
class _ListRowPosition extends InheritedWidget {
  const _ListRowPosition({
    super.key,
    required this.radius,
    required super.child,
  });
  final BorderRadius radius;

  static BorderRadius? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ListRowPosition>()?.radius;

  @override
  bool updateShouldNotify(_ListRowPosition oldWidget) =>
      radius != oldWidget.radius;
}
