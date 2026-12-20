import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class SelectMenuPreview extends StatefulWidget {
  const SelectMenuPreview({super.key});
  @override
  State<SelectMenuPreview> createState() => _SelectMenuPreviewState();
}

class _SelectMenuPreviewState extends State<SelectMenuPreview> {
  var _layout = 0;
  var _view = '默认视图';
  int? _year = 2026;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space12,
    children: [
      SfSelectMenu<int>(
        value: _layout,
        tooltip: '选择布局',
        variant: SfSelectMenuVariant.outlined,
        showSelectedLeading: true,
        options: const [
          SfSelectOption(
            value: 0,
            label: '列表布局',
            description: '逐行显示详细内容',
            leading: Icon(Icons.list_rounded),
          ),
          SfSelectOption(
            value: 1,
            label: '网格布局',
            description: '每行显示多个项目',
            leading: Icon(Icons.grid_view_rounded),
          ),
          SfSelectOption(
            value: 2,
            label: '瀑布流',
            enabled: false,
            leading: Icon(Icons.view_quilt_outlined),
          ),
        ],
        onChanged: (v) => setState(() => _layout = v),
      ),
      SfSelectMenu<String>.custom(
        value: _view,
        options: const [
          SfSelectOption(value: '默认视图', label: '默认视图'),
          SfSelectOption(value: '我的收藏', label: '我的收藏'),
        ],
        actions: [
          SfMenuItem.action(
            label: '管理视图',
            leading: const Icon(Icons.settings_outlined),
            onPressed: () => showcaseMessage(context, '管理视图'),
          ),
        ],
        onChanged: (v) => setState(() => _view = v),
        triggerBuilder: (context, option, open, press) => SfButton(
          label: option!.label,
          style: const SfButtonStyle.secondary(),
          onPressed: press,
          trailing: Icon(open ? Icons.expand_less : Icons.expand_more),
        ),
      ),
      SfSelectMenu<int?>(
        value: _year,
        variant: SfSelectMenuVariant.plain,
        tooltip: '选择年份',
        options: [
          const SfSelectOption(value: null, label: '全部年份'),
          for (var year = 2000; year <= 2030; year++)
            SfSelectOption(value: year, label: '$year 年'),
        ],
        onChanged: (v) => setState(() => _year = v),
      ),
    ],
  );
}
