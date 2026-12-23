import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/design_system.dart';

class CascadeMultiSelectPreview extends StatefulWidget {
  const CascadeMultiSelectPreview({super.key});
  @override
  State<CascadeMultiSelectPreview> createState() =>
      _CascadeMultiSelectPreviewState();
}

class _CascadeMultiSelectPreviewState extends State<CascadeMultiSelectPreview> {
  Set<String> _selected = {'parent', 'child'};

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton(
        onPressed: () async {
          final selected = await showSfSingleCascaderSheet<String>(
            context: context,
            title: '选择项目',
            options: _options,
            layout: SfCascaderLayout.tabs,
          );
          if (selected != null && mounted) {
            setState(() => _selected = {selected});
          }
        },
        child: const Text('单选'),
      ),
      OutlinedButton.icon(
        onPressed: () async {
          final selected = await showSfMultiCascaderSheet<String>(
            context: context,
            title: '选择项目',
            options: _options,
            selectedValues: _selected,
            layout: SfCascaderLayout.columns,
          );
          if (selected != null && mounted) {
            setState(() => _selected = selected);
          }
        },
        icon: const Icon(RemixIcons.node_tree),
        label: const Text('多选'),
      ),
    ],
  );
}

const _options = <SfPickerOption<String>>[
  SfPickerOption(
    value: 'parent',
    label: '父级项目',
    children: [
      SfPickerOption(
        value: 'child',
        label: '子级项目',
        children: [SfPickerOption(value: 'grandchild', label: '孙级项目')],
      ),
    ],
  ),
  SfPickerOption(value: 'sibling', label: '同级项目'),
];
