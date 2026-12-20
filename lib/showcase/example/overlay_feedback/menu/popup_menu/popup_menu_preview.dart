import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class PopupMenuPreview extends StatefulWidget {
  const PopupMenuPreview({super.key});
  @override
  State<PopupMenuPreview> createState() => _PopupMenuPreviewState();
}

class _PopupMenuPreviewState extends State<PopupMenuPreview> {
  var _density = 0;
  var _chart = '柱状图';
  var _heat = true;
  var _metric = '支出';

  Widget _menu(String label, List<SfMenuItem> items) => SfPopupMenu(
    items: items,
    triggerBuilder: (context, open, press) => SfButton(
      label: label,
      style: const SfButtonStyle.secondary(),
      onPressed: press,
      trailing: const Icon(Icons.more_horiz_rounded),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space12,
    children: [
      _menu('文件操作', [
        SfMenuItem.action(
          label: '复制',
          leading: const Icon(Icons.copy_rounded),
          onPressed: () => showcaseMessage(context, '已复制'),
        ),
        const SfMenuItem.action(
          label: '重命名',
          leading: Icon(Icons.edit_outlined),
          onPressed: null,
        ),
        SfMenuItem.submenu(
          label: '导出',
          leading: const Icon(Icons.file_download_outlined),
          items: [
            for (final format in ['图片', '表格'])
              SfMenuItem.action(
                label: '导出为$format',
                onPressed: () => showcaseMessage(context, '已选择$format'),
              ),
          ],
        ),
        const SfMenuItem.divider(),
        SfMenuItem.action(
          label: '删除',
          tone: SfActionTone.danger,
          leading: const Icon(Icons.delete_outline),
          onPressed: () => showcaseMessage(context, '已删除示例文件'),
        ),
      ]),
      _menu('视图设置', [
        const SfMenuItem.header(label: '图表类型'),
        for (final chart in ['柱状图', '折线图'])
          SfMenuItem.choice(
            label: chart,
            selected: _chart == chart,
            onPressed: () => setState(() => _chart = chart),
          ),
        const SfMenuItem.divider(),
        SfMenuItem.toggle(
          label: '热力图',
          value: _heat,
          onChanged: (v) => setState(() => _heat = v),
        ),
        if (_heat)
          SfMenuItem.select<String>(
            label: '热力维度',
            value: _metric,
            options: const [
              SfSelectOption(value: '支出', label: '支出'),
              SfSelectOption(value: '收入', label: '收入'),
              SfSelectOption(value: '笔数', label: '笔数'),
            ],
            onChanged: (v) => setState(() => _metric = v),
          ),
      ]),
      _menu('自定义控件', [
        SfMenuItem.custom(
          label: '显示密度',
          child: SfSegmentedButton<int>(
            segments: const [
              SfSegment(value: 0, label: '紧凑'),
              SfSegment(value: 1, label: '舒展'),
            ],
            selected: _density,
            onChanged: (v) => setState(() => _density = v),
          ),
        ),
      ]),
    ],
  );
}
