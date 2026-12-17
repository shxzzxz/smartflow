import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/layout/page_background/app_page_background.dart';
import 'package:smartflow/design_system/widget/navigation/page_header/app_page_header_background_scope.dart';

/// 项目页面外壳；Scaffold 保留原生行为，背景由当前主题统一绘制。
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    this.body,
    this.appBar,
    this.backgroundColor,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.extendBody = false,
    this.resizeToAvoidBottomInset,
  });

  final Widget? body;
  final PreferredSizeWidget? appBar;
  final Color? backgroundColor;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool extendBody;
  final bool? resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) => AppPageBackground(
    color: backgroundColor,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: appBar,
      body: body == null
          ? null
          : Builder(
              builder: (context) => AppPageHeaderBackgroundScope(
                topInset: MediaQuery.paddingOf(context).top,
                child: body!,
              ),
            ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      extendBody: extendBody,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    ),
  );
}
