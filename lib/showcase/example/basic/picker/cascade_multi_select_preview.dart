import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/widget/picker/app_cascade_multi_select.dart';

class CascadeMultiSelectPreview extends StatefulWidget {
  const CascadeMultiSelectPreview({super.key});
  @override
  State<CascadeMultiSelectPreview> createState() =>
      _CascadeMultiSelectPreviewState();
}

class _CascadeMultiSelectPreviewState extends State<CascadeMultiSelectPreview> {
  Set<String> _selectedCascadeValues = {'parent', 'child'};

  @override
  Widget build(BuildContext context) => _cascadeMultiSelectPreview();

  Widget _cascadeMultiSelectPreview() {
    return Row(
      children: [
        Expanded(child: Text('已选 ${_selectedCascadeValues.length} 项')),
        OutlinedButton.icon(
          onPressed: () async {
            final selected = await showAppCascadeMultiSelectSheet<String>(
              context: context,
              title: '选择项目',
              sections: const [
                AppCascadeSelectionSection(
                  label: '示例分组',
                  nodes: [
                    AppCascadeSelectionNode(
                      value: 'parent',
                      label: '父级项目',
                      children: [
                        AppCascadeSelectionNode(
                          value: 'child',
                          label: '子级项目',
                          children: [
                            AppCascadeSelectionNode(
                              value: 'grandchild',
                              label: '孙级项目',
                            ),
                          ],
                        ),
                      ],
                    ),
                    AppCascadeSelectionNode(value: 'sibling', label: '同级项目'),
                  ],
                ),
              ],
              selectedValues: _selectedCascadeValues,
            );
            if (selected == null || !mounted) return;
            setState(() => _selectedCascadeValues = selected);
          },
          icon: const Icon(RemixIcons.node_tree),
          label: const Text('打开'),
        ),
      ],
    );
  }
}
