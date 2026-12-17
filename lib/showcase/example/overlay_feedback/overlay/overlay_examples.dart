import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'bottom_sheet/bottom_sheet_preview.dart';
import 'confirm_dialog/confirm_dialog_preview.dart';
import 'input_dialog/input_dialog_preview.dart';

final overlayExamples = <ShowcaseExample>[
  for (final entry in const [
    ('confirmDialog', '确认对话框', 'AlertDialog', ConfirmDialogPreview()),
    ('inputDialog', '输入对话框', 'AlertDialog / TextField', InputDialogPreview()),
    ('bottomSheet', '底部面板', 'BottomSheet', BottomSheetPreview()),
  ])
    ShowcaseExample(
      id: entry.$1,
      category: '对话框与面板',
      title: entry.$2,
      componentNames: entry.$3,
      keywords: ['弹层', '关闭', '取消', entry.$2],
      description: '使用项目主题展示${entry.$2}与结果回传。',
      previewBuilder: (_) => entry.$4,
    ),
];
