import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

/// 词表名称的文本输入对话框，新建与重命名共用；返回 null 表示取消。
Future<String?> promptName(
  BuildContext context, {
  required String title,
  required String hintText,
  String initialText = '',
  int maxLength = 20,
}) => showSfInputDialog(
  context: context,
  title: title,
  hintText: hintText,
  initialValue: initialText,
  maxLength: maxLength,
);
