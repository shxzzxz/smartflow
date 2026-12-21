import 'package:smartflow/design_system/design_system.dart';
import 'package:flutter/material.dart';
import '../../shared/view_model/ui_action_outcome.dart';

Future<bool> confirmDiscardAssetViewChanges(BuildContext context) =>
    showSfConfirmDialog(
      context: context,
      title: '放弃未保存的修改？',
      cancelLabel: '继续编辑',
      confirmLabel: '放弃修改',
      confirmTone: SfActionTone.danger,
    );

void showAssetViewFailure<T>(BuildContext context, UiActionOutcome<T> outcome) {
  if (outcome case UiActionFailure<T>(:final error)) {
    showSfSnackBar(
      context: context,
      message: error.message,
      tone: SfStatusTone.danger,
    );
  }
}
