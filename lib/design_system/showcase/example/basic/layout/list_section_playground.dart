import 'package:smartflow/design_system/showcase/framework/showcase_playground.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_controls.dart';

class ListPlayground extends StatefulWidget {
  const ListPlayground({super.key});
  @override
  State<ListPlayground> createState() => _ListPlaygroundState();
}

class _ListPlaygroundState extends State<ListPlayground> {
  var _header = true;
  var _action = false;
  var _actions = 0;
  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    previewOnPage: true,
    onReset: () => setState(() {
      _header = true;
      _action = false;
      _actions = 0;
    }),
    preview: AppListSection(
      header: _header
          ? AppSectionHeader(
              title: '列表分组',
              trailing: _action
                  ? TextButton(
                      onPressed: () => setState(() => _actions++),
                      child: Text('操作 $_actions'),
                    )
                  : null,
            )
          : null,
      children: const [
        ListTile(title: Text('第一项'), subtitle: Text('辅助说明')),
        ListTile(title: Text('第二项')),
      ],
    ),
    controls: [
      ShowcaseToggle(
        label: '分组标题',
        property: 'header',
        value: _header,
        onChanged: (value) => setState(() => _header = value),
      ),
      ShowcaseToggle(
        label: '标题操作',
        property: 'header.trailing',
        value: _action,
        onChanged: (value) => setState(() => _action = value),
      ),
    ],
  );
}
