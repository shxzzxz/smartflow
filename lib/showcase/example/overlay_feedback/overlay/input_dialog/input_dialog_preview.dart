import 'package:flutter/material.dart';

import '../overlay_preview.dart';

class InputDialogPreview extends StatelessWidget {
  const InputDialogPreview({super.key});
  @override
  Widget build(BuildContext context) => OverlayPreview(
    open: (context) => showDialog<String>(
      context: context,
      builder: (_) => const _InputDialog(),
    ),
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
