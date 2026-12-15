import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/form/app_form_section.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class FormSectionPreview extends StatelessWidget {
  const FormSectionPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return AppFormSection(
      title: '分组标题',
      description: '这是分组的说明文案',
      trailing: TextButton(
        onPressed: () => showcaseMessage(context, '分组操作已触发'),
        child: const Text('操作'),
      ),
      children: const [
        AppPlainValueRow(label: '字段名称', value: '字段内容'),
        AppPlainValueRow(label: '另一字段', value: '另一内容'),
      ],
    );
  }
}
