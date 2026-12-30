import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';

Widget buttonRow(List<Widget> children) => Wrap(
  alignment: WrapAlignment.spaceEvenly,
  crossAxisAlignment: WrapCrossAlignment.center,
  spacing: AppSpacing.space8,
  runSpacing: AppSpacing.space12,
  children: children,
);
