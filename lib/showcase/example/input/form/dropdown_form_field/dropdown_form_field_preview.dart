import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class DropdownFormFieldPreview extends StatefulWidget {
  const DropdownFormFieldPreview({super.key});

  @override
  State<DropdownFormFieldPreview> createState() =>
      _DropdownFormFieldPreviewState();
}

class _DropdownFormFieldPreviewState extends State<DropdownFormFieldPreview> {
  var _selectedOption = '选项一';

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
    children: [
      AppDropdownFormField<String>(
        value: _selectedOption,
        labelText: '下拉字段',
        items: const [
          DropdownMenuItem(value: '选项一', child: Text('选项一')),
          DropdownMenuItem(value: '选项二', child: Text('选项二')),
        ],
        onChanged: (value) {
          if (value != null) setState(() => _selectedOption = value);
        },
      ),
    ],
  );
}
