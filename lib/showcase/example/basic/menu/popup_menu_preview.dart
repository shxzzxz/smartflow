import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/menu/app_popup_menu_button.dart';
import 'package:smartflow/design_system/widget/selection/app_sliding_segmented_control.dart';

class PopupMenuPreview extends StatefulWidget {
  const PopupMenuPreview({super.key});
  @override
  State<PopupMenuPreview> createState() => _PopupMenuPreviewState();
}

class _PopupMenuPreviewState extends State<PopupMenuPreview> {
  var _selectedMenuOption = 0;
  var _menuSwitchOn = true;
  var _menuDensity = 0;
  var _menuActionCount = 0;

  @override
  Widget build(BuildContext context) => _popupMenuPreview();

  Widget _popupMenuPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space12,
      children: [
        Row(
          children: [
            AppPopupMenuButton(
              tooltip: '图表设置',
              icon: RemixIcons.settings_3_line,
              items: [
                AppPopupMenuChoice(
                  label: '柱状图',
                  icon: RemixIcons.bar_chart_line,
                  selected: _selectedMenuOption == 0,
                  onPressed: () => setState(() => _selectedMenuOption = 0),
                ),
                AppPopupMenuChoice(
                  label: '曲线',
                  icon: RemixIcons.line_chart_line,
                  selected: _selectedMenuOption == 1,
                  onPressed: () => setState(() => _selectedMenuOption = 1),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.space12),
            Text(_selectedMenuOption == 0 ? '当前：柱状图' : '当前：曲线'),
          ],
        ),
        Row(
          children: [
            AppPopupMenuButton(
              tooltip: '视图设置',
              icon: RemixIcons.settings_3_line,
              items: [
                AppPopupMenuToggle(
                  label: '显示图例',
                  icon: RemixIcons.eye_line,
                  value: _menuSwitchOn,
                  onChanged: (value) => setState(() => _menuSwitchOn = value),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.space12),
            Text(_menuSwitchOn ? '图例：显示' : '图例：隐藏'),
          ],
        ),
        Row(
          children: [
            AppPopupMenuButton(
              tooltip: '更多操作',
              icon: RemixIcons.more_2_fill,
              items: [
                AppPopupMenuAction(
                  label: '刷新数据',
                  icon: RemixIcons.refresh_line,
                  onPressed: () => setState(() => _menuActionCount += 1),
                ),
                const AppPopupMenuAction(
                  label: '暂不可用',
                  icon: RemixIcons.forbid_line,
                  onPressed: null,
                ),
                AppPopupMenuControl(
                  label: '显示密度',
                  child: AppSlidingSegmentedControl<int>(
                    segments: const [
                      AppSegment(value: 0, label: '紧凑'),
                      AppSegment(value: 1, label: '舒展'),
                    ],
                    selected: _menuDensity,
                    onChanged: (value) => setState(() => _menuDensity = value),
                  ),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.space12),
            Text('刷新次数：$_menuActionCount'),
          ],
        ),
      ],
    );
  }
}
