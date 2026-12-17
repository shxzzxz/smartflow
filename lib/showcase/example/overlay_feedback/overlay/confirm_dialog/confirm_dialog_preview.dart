import 'package:flutter/material.dart';

import '../overlay_preview.dart';

class ConfirmDialogPreview extends StatelessWidget {
  const ConfirmDialogPreview({super.key});
  @override
  Widget build(BuildContext context) => OverlayPreview(
    open: (context) => showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认操作'),
        content: const Text('这里展示操作说明与确认按钮。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop('已确认'),
            child: const Text('确认'),
          ),
        ],
      ),
    ),
  );
}
