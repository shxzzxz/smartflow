import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/physics.dart';

import '../../../theme/app_text_styles.dart';
import '../../../theme/sf_button_theme.dart';
import '../../../token/component.dart';
import '../../../token/motion.dart';
import '../../../token/spacing.dart';
import '../../../token/typography.dart';
import '../../../util/app_disabled_opacity.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../../navigation/header_select_button/app_header_select_button.dart';
import '../../menu/select_menu/app_select.dart';
import '../../navigation/page_header/app_header_control_surface.dart';
import '../press_feedback/sf_press_feedback.dart';
import '../button/sf_button_style.dart';

enum SfSegmentLayout { compact, expanded, intrinsic }

enum SfSegmentOverflow { scroll, menu }

class SfSegment<T> {
  const SfSegment({
    required this.value,
    required this.label,
    this.icon,
    this.selectedIcon,
    this.enabled = true,
    this.tooltip,
  });
  final T value;
  final String label;
  final IconData? icon, selectedIcon;
  final bool enabled;
  final String? tooltip;
}

/// 受控互斥单选。拖动只预览位置，松手由上层决定是否接受新值。
class SfSegmentedButton<T> extends StatelessWidget {
  const SfSegmentedButton({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.style,
    this.layout = SfSegmentLayout.compact,
    this.overflow = SfSegmentOverflow.scroll,
    this.dragEnabled = true,
    this.hapticFeedback = true,
    this.header = false,
  });

  final List<SfSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;
  final SfButtonStyle? style;
  final SfSegmentLayout layout;
  final SfSegmentOverflow overflow;
  final bool dragEnabled, hapticFeedback, header;

  void _choose(int index) {
    if (onChanged == null || !segments[index].enabled) return;
    if (hapticFeedback && selected != segments[index].value) {
      HapticFeedback.selectionClick();
    }
    onChanged!(segments[index].value);
  }

  @override
  Widget build(BuildContext context) {
    final index = segments.indexWhere((item) => item.value == selected);
    assert(segments.length >= 2 && index >= 0);
    assert(
      segments.map((item) => item.value).toSet().length == segments.length,
    );
    final theme = SfButtonTheme.of(context, family: SfButtonFamily.segmented);
    final spec = theme.resolve(style, SfButtonPreset.tonal);
    final colors = Theme.of(context).colorScheme;
    final accent = switch (spec.colors?.tone ?? SfActionTone.primary) {
      SfActionTone.primary => colors.primary,
      SfActionTone.neutral => colors.onSurface,
      SfActionTone.danger => colors.error,
    };
    final direction = Directionality.of(context);
    final padding =
        spec.padding?.resolve(direction) ??
        EdgeInsets.symmetric(
          horizontal: overflow == SfSegmentOverflow.menu
              ? AppSpacing.space6
              : AppSpacing.space10,
          vertical: AppSpacing.space6,
        );
    final iconSize = spec.iconSize ?? AppSpacing.space16;
    final spacing = spec.spacing ?? AppSpacing.space4;
    TextStyle labelStyle(bool active, bool enabled) {
      final base =
          spec.labelStyle ??
          (header
              ? context.appTextStyles.segmentedControlLabel(selected: active)
              : context.appTextStyles
                    .quickActionLabel(selected: active)
                    .copyWith(
                      fontSize: AppTypography.fontSizeSm,
                      height: AppTypography.lineHeightTitle,
                    ));
      final states = {
        if (active) WidgetState.selected,
        if (!enabled) WidgetState.disabled,
      };
      return base.copyWith(
        color:
            spec.colors?.foreground?.resolve(states) ??
            (!enabled
                ? colors.onSurface.withValues(
                    alpha: AppComponentTokens.disabledContentOpacity,
                  )
                : active
                ? accent
                : colors.onSurfaceVariant),
      );
    }

    // 预留两种字重和图标的较大值，切换选择时轨道宽度稳定。
    var height =
        spec.constraints?.minHeight ??
        switch (spec.size) {
          SfButtonSize.large => AppSpacing.space40,
          SfButtonSize.medium => AppSpacing.space32,
          SfButtonSize.small => AppSpacing.space28,
          null => header ? AppSpacing.space32 : AppSpacing.space28,
        };
    final widths = <double>[];
    final scaler = MediaQuery.textScalerOf(context);
    for (final segment in segments) {
      var width = 0.0;
      for (final active in [true, false]) {
        final painter = TextPainter(
          text: TextSpan(
            text: segment.label,
            style: labelStyle(active, segment.enabled),
          ),
          textScaler: scaler,
          textDirection: direction,
          maxLines: 1,
        )..layout();
        width = math.max(width, painter.width);
        height = math.max(height, painter.height + padding.vertical);
        painter.dispose();
      }
      if (segment.icon != null || segment.selectedIcon != null) {
        width += iconSize + spacing;
        height = math.max(height, iconSize + padding.vertical);
      }
      widths.add(
        math.max(width + padding.horizontal, spec.constraints?.minWidth ?? 0),
      );
    }
    final widest = widths.reduce(math.max);
    final natural = layout == SfSegmentLayout.intrinsic
        ? widths.reduce((a, b) => a + b)
        : widest * segments.length;
    const inset = AppSpacing.space2;
    final shape =
        spec.shape ??
        (spec.cornerRadius == null
            ? const StadiumBorder()
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(spec.cornerRadius!),
              ));
    Widget surface(Widget child) {
      if (header && spec.material == null) {
        return AppHeaderControlSurface(child: child);
      }
      return SfSurfaceLayer(
        backdrop: spec.materialBackdrop ?? true,
        material: (spec.material ?? SfSurfaceFinish.auto).resolve(
          context,
          automatic: SfSurfaceFinish.soft,
        ),
        shape: shape,
        color:
            spec.colors?.background?.resolve({}) ??
            colors.surfaceContainerHighest,
        child: child,
      );
    }

    final control = LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - 2 * inset;
        final oversized = natural > available;
        if (oversized && overflow == SfSegmentOverflow.menu) {
          final current = segments[index];
          return MergeSemantics(
            child: Semantics(
              selected: true,
              child: surface(
                AppHeaderSelectButton<T>(
                  label: current.label,
                  tooltip: '选择：${current.label}',
                  value: selected,
                  onChanged: onChanged == null
                      ? null
                      : (value) => _choose(
                          segments.indexWhere((s) => s.value == value),
                        ),
                  options: [
                    for (final s in segments)
                      AppSelectOption(
                        value: s.value,
                        label: s.label,
                        icon: s.icon,
                        enabled: s.enabled,
                      ),
                  ],
                  maxWidth: constraints.maxWidth,
                  showDropdownIcon: true,
                  textStyle: labelStyle(true, true),
                ),
              ),
            ),
          );
        }
        final expand =
            layout == SfSegmentLayout.expanded &&
            constraints.hasBoundedWidth &&
            !oversized;
        final total = expand ? available : natural;
        final rects = <Rect>[];
        var x = 0.0;
        for (final width in widths) {
          final cell = layout == SfSegmentLayout.intrinsic
              ? width
              : total / segments.length;
          rects.add(
            Rect.fromLTWH(
              direction == TextDirection.ltr ? x : total - x - cell,
              0,
              cell,
              height,
            ),
          );
          x += cell;
        }
        final track = surface(
          Padding(
            padding: const EdgeInsets.all(inset),
            child: SizedBox(
              width: total,
              height: height,
              child: _Track(
                rects: rects,
                selected: index,
                shape: shape,
                indicator:
                    spec.colors?.background?.resolve({WidgetState.selected}) ??
                    colors.surfaceContainerLowest,
                onSelect: onChanged != null && dragEnabled && !oversized
                    ? _choose
                    : null,
                children: [
                  for (var i = 0; i < segments.length; i++)
                    _cell(
                      context,
                      i,
                      labelStyle(index == i, segments[i].enabled),
                      iconSize,
                      spacing,
                      shape,
                    ),
                ],
              ),
            ),
          ),
        );
        if (oversized) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: track,
          );
        }
        return Align(
          widthFactor: 1,
          heightFactor: 1,
          alignment: AlignmentDirectional.centerStart,
          child: track,
        );
      },
    );
    return onChanged == null
        ? AppDisabledOpacity.wrap(context, control)
        : control;
  }

  Widget _cell(
    BuildContext context,
    int index,
    TextStyle textStyle,
    double iconSize,
    double spacing,
    OutlinedBorder shape,
  ) {
    final item = segments[index];
    final active = item.value == selected;
    final enabled = onChanged != null && item.enabled;
    final icon = active ? item.selectedIcon ?? item.icon : item.icon;
    final cell = Semantics(
      button: true,
      selected: active,
      enabled: enabled,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: shape,
          onTap: enabled ? () => _choose(index) : null,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: spacing,
            children: [
              if (icon != null)
                Icon(icon, size: iconSize, color: textStyle.color),
              Flexible(
                child: AnimatedDefaultTextStyle(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : AppMotion.durationStandard,
                  style: textStyle,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return item.tooltip == null
        ? cell
        : Tooltip(message: item.tooltip!, child: cell);
  }
}

class _Track extends StatefulWidget {
  const _Track({
    required this.rects,
    required this.selected,
    required this.indicator,
    required this.shape,
    required this.onSelect,
    required this.children,
  });
  final List<Rect> rects;
  final int selected;
  final Color indicator;
  final OutlinedBorder shape;
  final ValueChanged<int>? onSelect;
  final List<Widget> children;
  @override
  State<_Track> createState() => _TrackState();
}

class _TrackState extends State<_Track> with TickerProviderStateMixin {
  Rect get _target => widget.rects[widget.selected];
  late final _center = AnimationController.unbounded(
    vsync: this,
    value: _target.center.dx,
  );
  late final _width = AnimationController.unbounded(
    vsync: this,
    value: _target.width,
  );
  late final _height = AnimationController.unbounded(vsync: this, value: 1);
  bool _reduce = false;
  bool _dragging = false;
  double _pointerX = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduce) _snap();
  }

  @override
  void didUpdateWidget(_Track oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      _settle();
    } else if (oldWidget.rects[oldWidget.selected] != _target ||
        widget.onSelect == null && _dragging) {
      _snap();
    }
  }

  void _snap() {
    _dragging = false;
    _center.value = _target.center.dx;
    _width.value = _target.width;
    _height.value = 1;
  }

  void _settle({bool cancel = false, double? velocity}) {
    _dragging = false;
    if (_reduce) return _snap();
    final spring = cancel ? SfButtonSpring.cancel : SfButtonSpring.release;
    spring.move(_center, _target.center.dx, velocity: velocity);
    spring.move(
      _width,
      _target.width,
      velocity: cancel ? 0 : _target.width * 3,
    );
    spring.move(_height, 1, velocity: cancel ? 0 : -4);
  }

  void _drag(double x) {
    if (!_dragging) return;
    final width = context.size!.width;
    _pointerX = x.clamp(0.0, width);
    // 按手指落点命中选项。指示器宽度跟随相邻项插值，长标签不会挡住两端的短项。
    final rects = widget.rects;
    final rtl = rects.first.left > rects.last.left;
    final first = rtl ? rects.last : rects.first;
    final last = rtl ? rects.first : rects.last;
    final bounded = x.clamp(first.center.dx, last.center.dx);
    for (var i = 1; i < rects.length; i++) {
      final from = rects[i - 1];
      final to = rects[i];
      final progress =
          (bounded - from.center.dx) / (to.center.dx - from.center.dx);
      if (progress >= 0 && progress <= 1) {
        _width.value = from.width + (to.width - from.width) * progress;
        break;
      }
    }
    final excess = x - bounded;
    _center.value = bounded + (_reduce ? 0 : excess * 8 / (excess.abs() + 32));
  }

  @override
  void dispose() {
    _center.dispose();
    _width.dispose();
    _height.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onSelect != null;
    // 已识别的水平拖动收到 PointerCancel 后，识别器仍可能调用 dragEnd。
    return Listener(
      onPointerCancel: (_) {
        if (_dragging) _settle(cancel: true);
      },
      child: GestureDetector(
        excludeFromSemantics: true,
        onHorizontalDragStart: !enabled
            ? null
            : (details) {
                _dragging = true;
                _drag(details.localPosition.dx);
                if (!_reduce) SfButtonSpring.press.move(_height, .9);
              },
        onHorizontalDragUpdate: !enabled
            ? null
            : (details) => _drag(details.localPosition.dx),
        onHorizontalDragCancel: !enabled
            ? null
            : () {
                if (_dragging) _settle(cancel: true);
              },
        onHorizontalDragEnd: !enabled
            ? null
            : (details) {
                if (!_dragging) return;
                final velocity = (details.primaryVelocity ?? 0).clamp(
                  -600.0,
                  600.0,
                );
                final target = widget.rects.indexWhere(
                  (r) => _pointerX >= r.left && _pointerX <= r.right,
                );
                final glide = FrictionSimulation(.01, _center.value, velocity);
                _settle(cancel: true, velocity: glide.dx(.025));
                if (target >= 0 && target != widget.selected) {
                  widget.onSelect!(target);
                }
              },
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: Listenable.merge([_width, _height, _center]),
              builder: (context, _) {
                final height = _target.height * _height.value.clamp(.8, 1.08);
                final width = math.max(0.0, _width.value);
                return Positioned(
                  left: _center.value - width / 2,
                  top: (_target.height - height) / 2,
                  width: width,
                  height: height,
                  child: DecoratedBox(
                    key: const ValueKey('segment-indicator'),
                    decoration: ShapeDecoration(
                      color: widget.indicator,
                      shape: widget.shape,
                      shadows: [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.shadow
                              .withValues(
                                alpha: AppComponentTokens.controlOverlayOpacity,
                              ),
                          blurRadius: AppSpacing.space4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            for (var i = 0; i < widget.rects.length; i++)
              Positioned.fromRect(
                rect: widget.rects[i],
                child: widget.children[i],
              ),
          ],
        ),
      ),
    );
  }
}
