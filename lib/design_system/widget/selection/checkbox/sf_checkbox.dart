import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../list/sf_list.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../selection_indicator.dart';
import '../selection_style.dart';

enum SfCheckboxShape { circle, roundedSquare }

@immutable
class SfCheckboxStyle {
  const SfCheckboxStyle({
    this.shape = SfCheckboxShape.circle,
    this.size = SfSelectionSize.medium,
    this.material = SfSurfaceFinish.soft,
    this.colors = const SfSelectionColors(),
  });
  final SfCheckboxShape shape;
  final SfSelectionSize size;
  final SfSurfaceFinish material;
  final SfSelectionColors colors;
}

/// null 表示由子项推导出的半选，点击后请求全选。
class SfCheckbox extends StatelessWidget {
  const SfCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.style = const SfCheckboxStyle(),
    this.hapticFeedback = true,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  });
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final SfCheckboxStyle style;
  final bool hapticFeedback, autofocus;
  final FocusNode? focusNode;
  final String? semanticLabel;

  void _toggle() {
    if (hapticFeedback) HapticFeedback.selectionClick();
    onChanged!(value != true);
  }

  /// 整行共享一个操作和焦点。分开导航的级联列表直接使用独立控件。
  static Widget tile({
    required bool? value,
    required ValueChanged<bool>? onChanged,
    required Widget title,
    Widget? subtitle,
    EdgeInsetsGeometry? contentPadding,
  }) {
    final checkbox = SfCheckbox(value: value, onChanged: onChanged);
    return MergeSemantics(
      child: SfListItem.custom(
        size: SfListItemSize.small,
        style: SfListItemStyle(padding: contentPadding),
        enabled: onChanged != null,
        leading: ExcludeFocus(child: IgnorePointer(child: checkbox)),
        onTap: onChanged == null ? null : checkbox._toggle,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [title, ?subtitle],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SelectionIndicator(
    value: value,
    size: style.size,
    material: style.material,
    colors: style.colors,
    kind: style.shape == SfCheckboxShape.circle
        ? IndicatorKind.circle
        : IndicatorKind.square,
    onTap: onChanged == null ? null : _toggle,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    autofocus: autofocus,
  );
}
