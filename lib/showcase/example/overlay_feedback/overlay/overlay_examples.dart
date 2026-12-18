import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'bottom_sheet/bottom_sheet_preview.dart';
import 'dialog/dialog_preview.dart';

final overlayExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'confirmDialog',
    category: '对话框与面板',
    title: '对话框',
    componentNames: 'SfDialog / SfDialogAction / SfDialogStyle',
    keywords: const [
      '弹层',
      '确认对话框',
      '输入对话框',
      'AlertDialog',
      'showSfDialog',
      'showSfConfirmDialog',
      'showSfInputDialog',
      'inputDialog',
      '取消',
    ],
    description: '切换呈现位置与材质，体验确认、输入和自定义操作。',
    previewBuilder: (_) => const DialogPreview(),
    playgroundBuilder: (_) => const DialogPlayground(),
  ),
  ShowcaseExample(
    id: 'bottomSheet',
    category: '对话框与面板',
    title: '底部面板',
    componentNames: 'SfBottomSheet / SfSheetAction',
    keywords: const [
      '弹层',
      '操作面板',
      '操作列表',
      '展开',
      '拖拽',
      'showSfBottomSheet',
      'SfBottomSheet.actions',
    ],
    description: '调整高度与拖拽方式，体验列表选择、表单和操作面板。',
    previewBuilder: (_) => const BottomSheetPreview(),
    playgroundBuilder: (_) => const BottomSheetPlayground(),
  ),
];
