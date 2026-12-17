import 'package:smartflow/design_system/design_system.dart';
import 'package:flutter/material.dart';
import '../../shared/view_model/ui_action_outcome.dart';

Future<bool> confirmDiscardAssetViewChanges(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('放弃未保存的修改？'),
        actions: [
          SfButton(
            onPressed: () => Navigator.of(context).pop(false),
            label: '继续编辑',
            style: const SfButtonStyle.borderless(),
          ),
          SfButton(
            onPressed: () => Navigator.of(context).pop(true),
            label: '放弃修改',
            style: const SfButtonStyle.borderless(),
          ),
        ],
      ),
    ) ??
    false;

void showAssetViewFailure<T>(BuildContext context, UiActionOutcome<T> outcome) {
  if (outcome case UiActionFailure<T>(:final error)) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error.message)));
  }
}
