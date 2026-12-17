import 'package:flutter/widgets.dart';

import 'package:smartflow/design_system/token/form.dart';

/// 表单行和内部选择控件共用一层禁用样式，交互与语义由各控件处理。
class AppDisabledOpacity extends InheritedWidget {
  AppDisabledOpacity._(Widget child)
    : super(
        child: Opacity(opacity: AppFormTokens.disabledOpacity, child: child),
      );

  static Widget wrap(BuildContext context, Widget child) {
    if (context.dependOnInheritedWidgetOfExactType<AppDisabledOpacity>() !=
        null) {
      return child;
    }
    return AppDisabledOpacity._(child);
  }

  @override
  bool updateShouldNotify(AppDisabledOpacity oldWidget) => false;
}
