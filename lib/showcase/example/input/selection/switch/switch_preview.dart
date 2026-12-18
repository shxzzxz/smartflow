import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';

class SwitchPreview extends StatefulWidget {
  const SwitchPreview({super.key});
  @override
  State<SwitchPreview> createState() => _SwitchPreviewState();
}

class _SwitchPreviewState extends State<SwitchPreview> {
  bool _checked = false;
  bool _saving = false;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        title: const Text('同步账本'),
        trailing: SfSwitch(
          value: _checked,
          loading: _saving,
          thumbIcon: const Icon(Icons.sync_rounded),
          onChanged: (value) async {
            setState(() => _saving = true);
            await Future<void>.delayed(const Duration(milliseconds: 900));
            if (!mounted) return;
            setState(() {
              _checked = value;
              _saving = false;
            });
          },
        ),
      ),
      const ListTile(
        title: Text('紧凑 · 禁用'),
        trailing: SfSwitch(
          value: true,
          style: SfSwitchStyle(size: SfSwitchSize.small),
          onChanged: null,
        ),
      ),
    ],
  );
}
