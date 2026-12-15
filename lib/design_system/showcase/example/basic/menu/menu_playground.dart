import 'package:smartflow/design_system/showcase/framework/showcase_playground.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/menu/app_popup_menu_button.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_controls.dart';

class MenuPlayground extends StatefulWidget {
  const MenuPlayground({required this.kind, super.key});
  final String kind;
  @override
  State<MenuPlayground> createState() => _MenuPlaygroundState();
}

class _MenuPlaygroundState extends State<MenuPlayground> {
  var _selected = 0;
  var _alignment = AppSelectMenuAlignment.start;
  var _actions = 0;
  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    onReset: () => setState(() {
      _selected = 0;
      _alignment = AppSelectMenuAlignment.start;
      _actions = 0;
    }),
    preview: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space8,
      children: [
        if (widget.kind == 'selectMenu')
          AppSelectMenu<int>(
            value: _selected,
            alignment: _alignment,
            options: const [
              AppSelectOption(value: 0, label: '选项一'),
              AppSelectOption(value: 1, label: '选项二'),
            ],
            onChanged: (value) => setState(() => _selected = value),
            triggerBuilder: (_, option) => Padding(
              padding: const EdgeInsets.all(AppSpacing.space12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(option.label),
                  const Icon(Icons.expand_more_rounded),
                ],
              ),
            ),
          )
        else
          AppPopupMenuButton(
            tooltip: '预览菜单',
            icon: Icons.more_horiz_rounded,
            items: [
              AppPopupMenuAction(
                label: _selected == 0 ? '选项一' : '选项二',
                onPressed: () => setState(() => _actions++),
              ),
            ],
          ),
        Text(
          widget.kind == 'selectMenu'
              ? '当前选中：${_selected + 1}'
              : '已触发 $_actions 次',
        ),
      ],
    ),
    controls: [
      ShowcaseChoice<int>(
        label: widget.kind == 'selectMenu' ? '选中值' : '操作文案',
        property: widget.kind == 'selectMenu' ? 'value' : 'items',
        value: _selected,
        options: const {0: '选项一', 1: '选项二'},
        onChanged: (value) => setState(() => _selected = value),
      ),
      if (widget.kind == 'selectMenu')
        ShowcaseChoice<AppSelectMenuAlignment>(
          label: '对齐',
          property: 'alignment',
          value: _alignment,
          options: {
            for (final value in AppSelectMenuAlignment.values)
              value: value.name,
          },
          onChanged: (value) => setState(() => _alignment = value),
        ),
    ],
  );
}
