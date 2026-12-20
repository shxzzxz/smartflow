import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'menu_playground.dart';
import 'popup_menu/popup_menu_preview.dart';
import 'select_menu/select_menu_preview.dart';

final menusExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'popupMenu',
    category: '菜单',
    title: '弹出菜单',
    componentNames: 'SfPopupMenu / SfMenuItem / SfMenuStyle',
    keywords: ['更多', '设置', '开关', '二级菜单', '级联', 'SfMenuColors'],
    description: '组合命令操作与保持菜单打开的设置控件。',
    previewBuilder: (_) => const PopupMenuPreview(),
    playgroundBuilder: (_) => const MenuPlayground(select: false),
  ),
  ShowcaseExample(
    id: 'selectMenu',
    category: '菜单',
    title: '选择菜单',
    componentNames: 'SfSelectMenu / SfSelectOption / SfMenuStyle',
    keywords: ['下拉选择', '筛选', '选择粒度', 'dropdown', '图标', '定位'],
    description: '从下拉按钮或自定义入口选择当前值。',
    previewBuilder: (_) => const SelectMenuPreview(),
    playgroundBuilder: (_) => const MenuPlayground(select: true),
  ),
];
