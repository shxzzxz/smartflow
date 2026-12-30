import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/app_text_styles.dart';
import '../../../token/component.dart';
import '../../../token/motion.dart';
import '../../../token/spacing.dart';
import '../../../token/typography.dart';
import '../../../util/app_disabled_opacity.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../selection_style.dart';

enum SfStepperSize {
  small(AppSpacing.space32, AppSpacing.space18, AppTypography.fontSizeSm),
  medium(AppSpacing.space40, AppSpacing.space20, AppTypography.fontSizeMd);

  const SfStepperSize(this.height, this.iconSize, this.fontSize);
  final double height, iconSize, fontSize;
}

@immutable
class SfStepperStyle {
  const SfStepperStyle({
    this.material = SfSurfaceFinish.soft,
    this.colors = const SfSelectionColors(),
  });

  final SfSurfaceFinish material;
  final SfSelectionColors colors;
}

/// 受控整数步进器。步长超过剩余距离时，最后一步落在端点。
class SfStepper extends StatefulWidget {
  const SfStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min,
    this.max,
    this.step = 1,
    this.enabled = true,
    this.size = SfStepperSize.medium,
    this.style = const SfStepperStyle(),
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  }) : assert(step > 0),
       assert(min == null || min <= value),
       assert(max == null || max >= value);

  final int value, step;
  final int? min, max;
  final ValueChanged<int>? onChanged;
  final bool enabled, autofocus;
  final SfStepperSize size;
  final SfStepperStyle style;
  final FocusNode? focusNode;
  final String? semanticLabel;

  @override
  State<SfStepper> createState() => _SfStepperState();
}

class _SfStepperState extends State<SfStepper> {
  Timer? _repeat;
  bool _repeatingIncrease = false;
  bool _showFocus = false;

  int? _next(bool increase) {
    if (!widget.enabled || widget.onChanged == null) return null;
    final value = widget.value;
    final limit = increase ? widget.max : widget.min;
    if (value == limit) return null;
    final next = increase ? value + widget.step : value - widget.step;
    // 原生整数溢出时也不能反向跳变。
    if (increase ? next <= value : next >= value) return limit;
    if (limit == null) return next;
    return increase ? math.min(next, limit) : math.max(next, limit);
  }

  void _change(bool increase) {
    final next = _next(increase);
    if (next != null) widget.onChanged!(next);
  }

  void _startRepeat(bool increase) {
    _stopRepeat();
    _repeatingIncrease = increase;
    _repeat = Timer.periodic(AppMotion.durationFast, (_) => _change(increase));
    _change(increase);
  }

  void _stopRepeat() {
    _repeat?.cancel();
    _repeat = null;
  }

  @override
  void didUpdateWidget(SfStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_repeat != null && _next(_repeatingIncrease) == null) _stopRepeat();
  }

  @override
  void dispose() {
    _stopRepeat();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lower = _next(false);
    final higher = _next(true);
    final enabled = lower != null || higher != null;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final control = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _change(true),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            _change(false),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _change(!rtl),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _change(rtl),
      },
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        descendantsAreFocusable: false,
        onShowFocusHighlight: (show) => setState(() => _showFocus = show),
        child: Semantics(
          container: true,
          excludeSemantics: true,
          enabled: enabled,
          label: widget.semanticLabel,
          value: widget.value.toString(),
          decreasedValue: lower?.toString(),
          increasedValue: higher?.toString(),
          onDecrease: lower == null ? null : () => _change(false),
          onIncrease: higher == null ? null : () => _change(true),
          child: Listener(
            onPointerUp: (_) => _stopRepeat(),
            onPointerCancel: (_) => _stopRepeat(),
            child: LayoutBuilder(builder: _buildControl),
          ),
        ),
      ),
    );
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: AppDisabledOpacity.boundary(
        context,
        enabled: enabled,
        child: control,
      ),
    );
  }

  Widget _buildControl(BuildContext context, BoxConstraints constraints) {
    final scheme = Theme.of(context).colorScheme;
    final style = widget.style;
    final size = widget.size;
    final accent = style.colors.active ?? scheme.primary;
    final inset = (kMinInteractiveDimension - size.height) / 2;
    final buttonWidth = math.min(
      kMinInteractiveDimension,
      constraints.maxWidth / 3,
    );
    final valueStyle = context.appTextStyles.formValueEmphasis.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      fontSize: size.fontSize,
      color: style.colors.mark ?? scheme.onSurface,
    );

    Widget button(bool increase) {
      final available = _next(increase) != null;
      final icon = Icon(
        increase ? Icons.add_rounded : Icons.remove_rounded,
        size: size.iconSize,
        color: available ? accent : scheme.onSurface,
      );
      return InkWell(
        customBorder: const StadiumBorder(),
        onTap: available ? () => _change(increase) : null,
        onLongPress: available ? () => _startRepeat(increase) : null,
        child: SizedBox(
          width: buttonWidth,
          height: kMinInteractiveDimension,
          child: available ? icon : AppDisabledOpacity.wrap(context, icon),
        ),
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          top: inset,
          bottom: inset,
          child: SfSurfaceLayer(
            material: style.material.resolve(
              context,
              automatic: SfSurfaceFinish.soft,
            ),
            backdrop: true,
            shape: const StadiumBorder(),
            color: style.colors.inactive ?? scheme.surfaceContainerHigh,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: StadiumBorder(
                  side: _showFocus
                      ? BorderSide(
                          color: accent,
                          width: AppComponentTokens.focusedOutlineWidth,
                        )
                      : BorderSide.none,
                ),
              ),
            ),
          ),
        ),
        Material(
          type: MaterialType.transparency,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              button(false),
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: size.height,
                    maxHeight: size.height,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.value.toString(),
                      style: valueStyle,
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                ),
              ),
              button(true),
            ],
          ),
        ),
      ],
    );
  }
}
