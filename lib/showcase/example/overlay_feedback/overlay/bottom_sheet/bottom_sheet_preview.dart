import 'package:flutter/material.dart';

import '../overlay_preview.dart';

class BottomSheetPreview extends StatelessWidget {
  const BottomSheetPreview({super.key});
  @override
  Widget build(BuildContext context) => OverlayPreview(
    open: (context) => showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('选择操作')),
            ListTile(
              title: const Text('操作一'),
              onTap: () => Navigator.of(sheetContext).pop('操作一'),
            ),
            ListTile(
              title: const Text('操作二'),
              onTap: () => Navigator.of(sheetContext).pop('操作二'),
            ),
          ],
        ),
      ),
    ),
  );
}
