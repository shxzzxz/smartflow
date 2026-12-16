import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';

class ListSectionPreview extends StatelessWidget {
  const ListSectionPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return AppListSection(
      header: const AppSectionHeader(
        title: '界面设置',
        subtitle: '控制应用的基础显示行为',
        trailing: Text('2 项'),
      ),
      children: const [
        ListTile(title: Text('记账悬浮按钮'), trailing: Text('开启')),
        ListTile(title: Text('导航栏文字'), trailing: Text('关闭')),
      ],
    );
  }
}
