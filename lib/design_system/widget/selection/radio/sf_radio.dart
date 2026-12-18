import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../selection_indicator.dart';
import '../selection_style.dart';

enum SfRadioVariant { dot, checkmark }

@immutable
class SfRadioStyle {
  const SfRadioStyle({
    this.variant = SfRadioVariant.dot,
    this.size = SfSelectionSize.medium,
    this.material = SfSurfaceFinish.soft,
    this.colors = const SfSelectionColors(),
  });
  final SfRadioVariant variant;
  final SfSelectionSize size;
  final SfSurfaceFinish material;
  final SfSelectionColors colors;
}

class SfRadio<T> extends StatefulWidget {
  const SfRadio({
    super.key,
    required this.value,
    this.enabled = true,
    this.toggleable = false,
    this.style = const SfRadioStyle(),
    this.hapticFeedback = true,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  });
  final T value;
  final bool enabled, toggleable, hapticFeedback, autofocus;
  final SfRadioStyle style;
  final FocusNode? focusNode;
  final String? semanticLabel;
  @override
  State<SfRadio<T>> createState() => _SfRadioState<T>();
}

class _SfRadioState<T> extends State<SfRadio<T>> with RadioClient<T> {
  final _localFocus = FocusNode();
  @override
  FocusNode get focusNode => widget.focusNode ?? _localFocus;
  @override
  T get radioValue => widget.value;
  @override
  bool get enabled => widget.enabled && registry != null;
  @override
  bool get tristate => widget.toggleable;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    registry = RadioGroup.maybeOf<T>(context);
  }

  @override
  void dispose() {
    registry = null;
    _localFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final selected = registry?.groupValue == widget.value;
    return SelectionIndicator(
      value: selected,
      size: style.size,
      material: style.material,
      colors: style.colors,
      kind: style.variant == SfRadioVariant.dot
          ? IndicatorKind.dot
          : IndicatorKind.checkmark,
      semanticLabel: widget.semanticLabel,
      focusNode: focusNode,
      autofocus: widget.autofocus,
      onTap: !enabled
          ? null
          : () {
              if (selected && !widget.toggleable) return;
              if (widget.hapticFeedback) HapticFeedback.selectionClick();
              registry!.onChanged(selected ? null : widget.value);
            },
    );
  }
}
