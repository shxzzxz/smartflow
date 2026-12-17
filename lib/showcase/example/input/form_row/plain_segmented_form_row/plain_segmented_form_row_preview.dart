import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class PlainSegmentedFormRowPreview extends StatefulWidget {
  const PlainSegmentedFormRowPreview({super.key});

  @override
  State<PlainSegmentedFormRowPreview> createState() =>
      _PlainSegmentedFormRowPreviewState();
}

class _PlainSegmentedFormRowPreviewState
    extends State<PlainSegmentedFormRowPreview> {
  var _selectedTermUnit = 0;

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
    children: [
      AppPlainSegmentedFormRow<int>(
        label: '默认分段',
        value: _selectedTermUnit,
        segments: const [
          SfSegment(value: 0, label: '期'),
          SfSegment(value: 1, label: '月'),
        ],
        onChanged: (value) => setState(() => _selectedTermUnit = value),
      ),
      const AppPlainSegmentedFormRow<int>(
        label: '禁用分段',
        value: 0,
        segments: [
          SfSegment(value: 0, label: '期'),
          SfSegment(value: 1, label: '月'),
        ],
        onChanged: null,
      ),
    ],
  );
}
