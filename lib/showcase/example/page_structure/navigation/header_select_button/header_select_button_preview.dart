import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

import '../header_stage.dart';

class HeaderSelectButtonPreview extends StatefulWidget {
  const HeaderSelectButtonPreview({super.key});

  @override
  State<HeaderSelectButtonPreview> createState() =>
      _HeaderSelectButtonPreviewState();
}

class _HeaderSelectButtonPreviewState extends State<HeaderSelectButtonPreview> {
  var _mode = 'default';

  @override
  Widget build(BuildContext context) => headerExample(
    context,
    '名称选择与工作流回调',
    AppPageHeader.custom(
      singleRow: true,
      leading: AppHeaderSelectButton<String>(
        label: _mode == 'default' ? '默认' : '自定义',
        tooltip: '选择模式',
        value: _mode,
        options: const [
          AppSelectOption(value: 'default', label: '默认'),
          AppSelectOption(value: 'custom', label: '自定义'),
        ],
        onChanged: (value) => setState(() => _mode = value),
      ),
      titleContent: const Text('首页'),
    ),
  );
}
