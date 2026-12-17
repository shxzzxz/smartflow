import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class ControlledFormFieldPreview extends StatefulWidget {
  const ControlledFormFieldPreview({super.key});

  @override
  State<ControlledFormFieldPreview> createState() =>
      _ControlledFormFieldPreviewState();
}

class _ControlledFormFieldPreviewState
    extends State<ControlledFormFieldPreview> {
  final _form = GlobalKey<FormState>();
  bool _value = false;

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: AppControlledFormField<bool>(
      value: _value,
      onChanged: (value) => setState(() => _value = value ?? false),
      builder: (context, value, errorText, onChanged) => Row(
        children: [
          AppSwitch(value: value ?? false, onChanged: onChanged),
          TextButton(
            onPressed: () => _form.currentState?.reset(),
            child: const Text('重置'),
          ),
        ],
      ),
    ),
  );
}
