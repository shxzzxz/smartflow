part of 'sf_menu.dart';

typedef _Activate =
    void Function(BuildContext context, SfMenuItem item, int index, bool child);

// 离场内容仅参与绘制。面板高度、焦点与点击区域跟随当前层级。
Widget _menuStack(Widget? current, List<Widget> previous) => Stack(
  children: [
    for (final old in previous)
      Positioned.fill(
        child: ExcludeFocus(
          child: ExcludeSemantics(child: IgnorePointer(child: old)),
        ),
      ),
    ?current,
  ],
);

class _MenuPanel extends StatelessWidget {
  const _MenuPanel({
    required this.width,
    required this.style,
    required this.items,
    required this.branch,
    required this.highlight,
    required this.inline,
    required this.side,
    required this.onBack,
    required this.onActivate,
  });
  final double width;

  final SfMenuStyle style;
  final List<SfMenuItem> items;
  final SfMenuItem? branch;
  final int? highlight;
  final bool inline, side;
  final VoidCallback onBack;
  final _Activate onActivate;

  @override
  Widget build(BuildContext context) {
    final child = inline || side;
    final duration = _duration(context, AppMotion.durationStandard);
    final visible = child ? branch!.items : items;
    final active = visible.indexWhere(
      (item) => item._kind == _Kind.choice && item.selected,
    );
    final leading = <bool>[];
    // 同组的图标保留同宽槽位，标题和分隔线开始新的一组。
    var start = 0;
    for (var i = 0; i <= visible.length; i++) {
      if (i < visible.length &&
          visible[i]._kind != _Kind.divider &&
          visible[i]._kind != _Kind.header) {
        continue;
      }
      final hasIcon = visible
          .getRange(start, i)
          .any((item) => item.leading != null);
      leading.addAll(List.filled(i - start, hasIcon));
      if (i < visible.length) leading.add(false);
      start = i + 1;
    }
    final level = child ? branch!.label : null;
    final list = _MenuList(
      level: level,
      selectedIndex: active < 0 ? -1 : active + (inline ? 2 : 0),
      children: [
        if (inline) ...[
          _MenuRow(
            item: SfMenuItem.action(
              label: branch!.label,
              leading: Icon(
                Directionality.of(context) == TextDirection.ltr
                    ? RemixIcons.arrow_left_s_line
                    : RemixIcons.arrow_right_s_line,
              ),
              onPressed: onBack,
            ),
            style: style,
            enabled: true,
            showLeading: true,
            highlighted: false,
            onPressed: (_) => onBack(),
          ),
          const _Divider(),
        ],
        for (var i = 0; i < visible.length; i++)
          _MenuRow(
            item: visible[i],
            valueMaxWidth: width * .38,
            style: style,
            showLeading: leading[i],
            highlighted: highlight == i && !child,
            enabled: visible[i]._enabled && !(child && visible[i]._branch),
            onPressed: (context) => onActivate(context, visible[i], i, child),
          ),
      ],
    );
    final content = FocusScope(
      key: ValueKey(level),
      autofocus: true,
      child: list,
    );
    final colors = Theme.of(context).colorScheme;
    return OverlaySurface(
      material: style.material,
      backgroundColor:
          style.colors.background ??
          (colors.brightness == Brightness.dark
              ? colors.surfaceContainerHigh
              : colors.surfaceContainerLowest),
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(style.cornerRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space6),
        child: duration == Duration.zero
            ? content
            : AnimatedSize(
                duration: duration,
                curve: AppMotion.dialogDecelerate,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: duration,
                  switchInCurve: AppMotion.dialogDecelerate,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: _slide,
                  layoutBuilder: _menuStack,
                  child: content,
                ),
              ),
      ),
    );
  }

  static Widget _slide(Widget child, Animation<double> animation) {
    final root = child.key == const ValueKey<String?>(null);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: Offset(root ? -.08 : .12, 0),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}

class _MenuList extends StatefulWidget {
  const _MenuList({
    required this.level,
    required this.selectedIndex,
    required this.children,
  });
  final String? level;
  final int selectedIndex;
  final List<Widget> children;

  @override
  State<_MenuList> createState() => _MenuListState();
}

class _MenuListState extends State<_MenuList> {
  final _selectedKey = GlobalKey();
  late final _initialIndex = widget.selectedIndex;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _scroll.offset != 0) return;
      final selected = _selectedKey.currentContext?.findRenderObject();
      if (selected != null) {
        _scroll.position.ensureVisible(selected, alignment: .5);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: PageStorageKey<String?>(widget.level),
    controller: _scroll,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          if (i == _initialIndex)
            KeyedSubtree(key: _selectedKey, child: widget.children[i])
          else
            widget.children[i],
      ],
    ),
  );
}
