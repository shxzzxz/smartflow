import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

import '../section_header/section_header_preview.dart';

class ListSectionPreview extends StatelessWidget {
  const ListSectionPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return AppListSection(
      header: const SectionHeaderPreview(),
      children: const [
        ListTile(title: Text('记账悬浮按钮'), trailing: Text('开启')),
        ListTile(title: Text('导航栏文字'), trailing: Text('关闭')),
      ],
    );
  }
}
