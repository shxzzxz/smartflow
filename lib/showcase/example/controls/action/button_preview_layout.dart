import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';

import 'button_stage.dart';

Widget buttonGroup(
  String title,
  List<Widget> rows, {
  ButtonBackground background = ButtonBackground.card,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: AppSpacing.space8,
  children: [
    AppSectionHeader(title: title),
    ButtonStage(
      background: background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space12,
        children: rows,
      ),
    ),
  ],
);

Widget buttonRow(List<Widget> children) => Wrap(
  alignment: WrapAlignment.spaceEvenly,
  crossAxisAlignment: WrapCrossAlignment.center,
  spacing: AppSpacing.space8,
  runSpacing: AppSpacing.space12,
  children: children,
);
