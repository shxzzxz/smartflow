import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class PlainChoiceChipFormRowPreview extends StatefulWidget {
  const PlainChoiceChipFormRowPreview({super.key});

  @override
  State<PlainChoiceChipFormRowPreview> createState() =>
      _PlainChoiceChipFormRowPreviewState();
}

class _PlainChoiceChipFormRowPreviewState
    extends State<PlainChoiceChipFormRowPreview> {
  var _alignment = 0;

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
    children: [
      AppPlainChoiceChipFormRow<int>(
        label: '对齐方式',
        value: _alignment,
        options: const [
          SfChipOption(value: 0, label: '左对齐'),
          SfChipOption(value: 1, label: '居中'),
          SfChipOption(value: 2, label: '右对齐'),
        ],
        onChanged: (value) => setState(() => _alignment = value),
      ),
      const AppPlainChoiceChipFormRow<int>(
        label: '禁用胶囊',
        reservedRows: 1,
        value: 1,
        options: [
          SfChipOption(value: 0, label: '按月'),
          SfChipOption(value: 1, label: '按年'),
        ],
      ),
    ],
  );
}
