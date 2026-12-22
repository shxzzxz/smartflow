import 'package:flutter/widgets.dart';

import 'package:smartflow/design_system/token/form.dart';

/// 表单行和内部选择控件共用一层禁用样式，交互与语义由各控件处理。
class AppDisabledOpacity extends InheritedWidget {
  AppDisabledOpacity._(
    Widget child, {
    this.dimmed = true,
    bool inherited = false,
  }) : super(
         child: Opacity(
           opacity: dimmed && !inherited ? AppFormTokens.disabledOpacity : 1,
           child: child,
         ),
       );

  final bool dimmed;

  static bool _alreadyDimmed(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AppDisabledOpacity>()
          ?.dimmed ??
      false;

  static Widget boundary(
    BuildContext context, {
    required bool enabled,
    required Widget child,
  }) {
    final inherited = _alreadyDimmed(context);
    return AppDisabledOpacity._(
      child,
      dimmed: inherited || !enabled,
      inherited: inherited,
    );
  }

  static Widget wrap(BuildContext context, Widget child) =>
      _alreadyDimmed(context) ? child : AppDisabledOpacity._(child);

  @override
  bool updateShouldNotify(AppDisabledOpacity oldWidget) =>
      dimmed != oldWidget.dimmed;
}
