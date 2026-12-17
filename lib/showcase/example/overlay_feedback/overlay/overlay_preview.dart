import 'package:flutter/material.dart';

class OverlayPreview extends StatefulWidget {
  const OverlayPreview({required this.open, super.key});

  final Future<String?> Function(BuildContext context) open;

  @override
  State<OverlayPreview> createState() => _OverlayPreviewState();
}

class _OverlayPreviewState extends State<OverlayPreview> {
  String? _result;

  Future<void> _open() async {
    final result = await widget.open(context);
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
