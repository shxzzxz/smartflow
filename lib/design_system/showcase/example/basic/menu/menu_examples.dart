import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/basic/menu/menu_playground.dart';
import 'package:smartflow/design_system/showcase/example/basic/menu/popup_menu_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/menu/select_menu_preview.dart';

final menusExamples = <ShowcaseExample>[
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
    componentNames:
        'AppSelectMenu / AppSelectOption / AppDropdown / AppHeaderSelectButton',
    keywords: ['选择', '菜单', '图标', '定位'],
    description: '由触发器打开锚定菜单并选择当前值。',
    previewBuilder: (_) => const SelectMenuPreview(),
    playgroundBuilder: (_) => const MenuPlayground(kind: 'selectMenu'),
  ),
];
