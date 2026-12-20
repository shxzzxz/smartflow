import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

import '../overlay/overlay_preview.dart';

class MenuPlayground extends StatefulWidget {
  const MenuPlayground({required this.select, super.key});
  final bool select;
  @override
  State<MenuPlayground> createState() => _MenuPlaygroundState();
}

class _MenuPlaygroundState extends State<MenuPlayground> {
  var _selected = 1;
  var _alignment = SfMenuAlignment.auto;
  var _position = SfMenuPosition.auto;
  var _material = SfSurfaceFinish.auto;
  var _variant = SfSelectMenuVariant.filled;
  var _size = SfButtonSize.medium;
  var _enabled = true;
  var _haptics = true;
  var _icons = true;
  var _matchWidth = false;
  var _legend = true;

  static const _periods = [
    SfSelectOption(
      value: 0,
      label: '按年',
      leading: Icon(Icons.date_range_rounded),
    ),
    SfSelectOption(
      value: 1,
      label: '按月',
      leading: Icon(Icons.calendar_month_rounded),
    ),
    SfSelectOption(value: 2, label: '按日', leading: Icon(Icons.today_rounded)),
  ];

  @override
  Widget build(BuildContext context) {
    final style = SfMenuStyle(material: _material);
    return ShowcasePlayground(
      preview: Center(
        child: widget.select
            ? SfSelectMenu<int>(
                options: _periods,
                value: _selected,
                onChanged: (value) => setState(() => _selected = value),
                tooltip: '选择周期',
                variant: _variant,
                size: _size,
                showSelectedLeading: _icons,
                expanded: _matchWidth,
                matchTriggerWidth: _matchWidth,
                style: style,
                position: _position,
                alignment: _alignment,
                enabled: _enabled,
                hapticFeedback: _haptics,
              )
            : SfPopupMenu.icon(
                tooltip: '预览菜单',
                icon: const Icon(Icons.more_horiz_rounded),
                style: style,
                position: _position,
                alignment: _alignment,
                enabled: _enabled,
                hapticFeedback: _haptics,
                items: [
                  SfMenuItem.action(
                    label: '刷新数据',
                    leading: _icons ? const Icon(Icons.refresh_rounded) : null,
                    onPressed: () => showcaseMessage(context, '已刷新'),
                  ),
                  const SfMenuItem.divider(),
                  SfMenuItem.toggle(
                    label: '显示图例',
                    leading: _icons
                        ? const Icon(Icons.visibility_outlined)
                        : null,
                    value: _legend,
                    onChanged: (v) => setState(() => _legend = v),
                  ),
                  SfMenuItem.select<int>(
                    label: '统计周期',
                    leading: _icons
                        ? const Icon(Icons.date_range_rounded)
                        : null,
                    value: _selected,
                    options: _periods,
                    onChanged: (v) => setState(() => _selected = v),
                  ),
                ],
              ),
      ),
      controls: [
        if (widget.select) ...[
          ShowcaseChoice(
            label: '触发器外观',
            property: 'variant',
            value: _variant,
            options: const {
              SfSelectMenuVariant.filled: '填充',
              SfSelectMenuVariant.outlined: '描边',
              SfSelectMenuVariant.plain: '无背景',
            },
            onChanged: (v) => setState(() => _variant = v),
          ),
          ShowcaseChoice(
            label: '尺寸',
            property: 'size',
            value: _size,
            options: const {
              SfButtonSize.small: '小',
              SfButtonSize.medium: '中',
              SfButtonSize.large: '大',
            },
            onChanged: (v) => setState(() => _size = v),
          ),
          ShowcaseToggle(
            label: '铺满并对齐宽度',
            property: 'expanded / matchTriggerWidth',
            value: _matchWidth,
            onChanged: (v) => setState(() => _matchWidth = v),
          ),
        ],
        ShowcaseChoice(
          label: '菜单材质',
          property: 'style.material',
          value: _material,
          options: overlayMaterials,
          onChanged: (v) => setState(() => _material = v),
        ),
        ShowcaseChoice(
          label: '水平对齐',
          property: 'alignment',
          value: _alignment,
          options: const {
            SfMenuAlignment.auto: '自动',
            SfMenuAlignment.start: '起始',
            SfMenuAlignment.center: '居中',
            SfMenuAlignment.end: '末端',
          },
          onChanged: (v) => setState(() => _alignment = v),
        ),
        ShowcaseChoice(
          label: '展开方向',
          property: 'position',
          value: _position,
          options: const {
            SfMenuPosition.auto: '自动',
            SfMenuPosition.above: '上方',
            SfMenuPosition.below: '下方',
          },
          onChanged: (v) => setState(() => _position = v),
        ),
        ShowcaseToggle(
          label: widget.select ? '显示选中图标' : '菜单项图标',
          property: widget.select ? 'showSelectedLeading' : 'items.leading',
          value: _icons,
          onChanged: (v) => setState(() => _icons = v),
        ),
        ShowcaseToggle(
          label: '触觉反馈',
          property: 'hapticFeedback',
          value: _haptics,
          onChanged: (v) => setState(() => _haptics = v),
        ),
        ShowcaseToggle(
          label: '启用',
          property: 'enabled',
          value: _enabled,
          onChanged: (v) => setState(() => _enabled = v),
        ),
      ],
    );
  }
}
