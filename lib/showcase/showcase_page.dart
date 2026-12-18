import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/application/shared/app_appearance_settings.dart';

import 'framework/showcase_controls.dart';
import 'framework/showcase_environment.dart';
import 'page/showcase_catalog_page.dart';

/// 应用内的组件目录，主题及参数覆盖不写入用户设置。
class ShowcasePage extends StatefulWidget {
  const ShowcasePage({
    this.appearance = const AppAppearanceSettings(),
    super.key,
  });

  final AppAppearanceSettings appearance;

  @override
  State<ShowcasePage> createState() => _ShowcasePageState();
}

class _ShowcasePageState extends State<ShowcasePage> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _heroController = HeroController();
  var _environment = const ShowcaseEnvironment();

  void _showEnvironment(BuildContext context) {
    showSfBottomSheet<void>(
      context: context,
      builder: (_) => SfBottomSheet(
        child: ShowcaseEnvironmentControls(
          environment: _environment,
          appTheme: Theme.of(this.context),
          appearance: widget.appearance,
          appMedia: MediaQuery.of(this.context),
          onChanged: (value) => setState(() => _environment = value),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _heroController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: _environment.resolveTheme(Theme.of(context), widget.appearance),
    child: ShowcaseMediaQuery(
      data: _environment.resolveMedia(MediaQuery.of(context)),
      child: ShowcasePropertyNames(
        visible: _environment.showPropertyNames,
        child: ScaffoldMessenger(
          child: NavigatorPopHandler<Object?>(
            onPopWithResult: (result) =>
                _navigatorKey.currentState!.pop(result),
            child: HeroControllerScope(
              controller: _heroController,
              child: Navigator(
                key: _navigatorKey,
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => ShowcaseCatalogPage(
                    onEnvironment: _showEnvironment,
                    onExit: Navigator.of(context).canPop()
                        ? () => Navigator.of(context).maybePop()
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
