import 'package:flutter/material.dart';

class OverlayPreview extends StatefulWidget {
  const OverlayPreview({required this.kind, super.key});

  final String kind;

  @override
  State<OverlayPreview> createState() => _OverlayPreviewState();
}

class _OverlayPreviewState extends State<OverlayPreview> {
  String? _result;

  Future<void> _open() async {
    final future = switch (widget.kind) {
      'inputDialog' => showDialog<String>(
        context: context,
        builder: (_) => const _InputDialog(),
      ),
      'bottomSheet' => showModalBottomSheet<String>(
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
      _ => showDialog<String>(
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
    };
    final result = await future;
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OutlinedButton(onPressed: _open, child: const Text('打开示例')),
      Text('结果：${_result ?? '未选择'}'),
    ],
  );
}

class _InputDialog extends StatefulWidget {
  const _InputDialog();

  @override
  State<_InputDialog> createState() => _InputDialogState();
}

class _InputDialogState extends State<_InputDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('输入名称'),
    content: TextField(controller: _controller, autofocus: true),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('取消'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(_controller.text),
        child: const Text('确认'),
      ),
    ],
  );
}
