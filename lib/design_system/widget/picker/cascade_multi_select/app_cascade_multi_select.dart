import 'package:flutter/widgets.dart';

import '../sf_cascader.dart';
import '../sf_picker.dart';

class AppCascadeSelectionNode<T> {
  const AppCascadeSelectionNode({
    required this.value,
    required this.label,
    this.children = const [],
  });

  const AppCascadeSelectionNode.group({
    required this.label,
    required this.children,
  }) : value = null;

  final T? value;
  final String label;
  final List<AppCascadeSelectionNode<T>> children;
}

class AppCascadeSelectionSection<T> {
  const AppCascadeSelectionSection({required this.nodes, this.label});

  final String? label;
  final List<AppCascadeSelectionNode<T>> nodes;
}

Future<Set<T>?> showAppCascadeMultiSelectSheet<T>({
  required BuildContext context,
  required String title,
  required List<AppCascadeSelectionSection<T>> sections,
  required Set<T> selectedValues,
  bool useRootNavigator = false,
}) => showSfMultiCascaderSheet<T>(
  context: context,
  title: title,
  options: [
    for (final section in sections)
      if (section.label case final label? when label.isNotEmpty)
        SfPickerOption<T>(
          value: null,
          label: label,
          children: [for (final node in section.nodes) _option(node)],
        )
      else
        for (final node in section.nodes) _option(node),
  ],
  selectedValues: selectedValues,
  useRootNavigator: useRootNavigator,
);

SfPickerOption<T> _option<T>(AppCascadeSelectionNode<T> node) =>
    SfPickerOption<T>(
      value: node.value,
      label: node.label,
      children: [for (final child in node.children) _option(child)],
    );
