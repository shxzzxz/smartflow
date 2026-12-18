import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'dropdown/dropdown_preview.dart';
import 'menu_playground.dart';
import 'popup_menu/popup_menu_preview.dart';
import 'select_menu/select_menu_preview.dart';

final menusExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'dropdown',
    category: '菜单',
    title: '下拉选择',
    componentNames: 'AppDropdown / AppSelectOption',
    keywords: ['下拉', '筛选', '选择粒度'],
    description: '打开下拉菜单切换当前值。',
    previewBuilder: (_) => const DropdownPreview(),
  ),
  ShowcaseExample(
    id: 'popupMenu',
    category: '菜单',
    title: '弹出菜单',
    componentNames: 'AppPopupMenuButton',
    keywords: ['菜单', '弹出', '更多', '设置', '开关'],
    description: '组合命令操作与保持菜单打开的设置控件。',
    previewBuilder: (_) => const PopupMenuPreview(),
    playgroundBuilder: (_) => const MenuPlayground(kind: 'popupMenu'),
  ),
  ShowcaseExample(
    id: 'selectMenu',
    category: '菜单',
    title: '选择菜单',
    componentNames: 'AppSelectMenu / AppSelectOption',
    keywords: ['选择', '菜单', '图标', '定位'],
    description: '由触发器打开锚定菜单并选择当前值。',
    previewBuilder: (_) => const SelectMenuPreview(),
    playgroundBuilder: (_) => const MenuPlayground(kind: 'selectMenu'),
  ),
];
