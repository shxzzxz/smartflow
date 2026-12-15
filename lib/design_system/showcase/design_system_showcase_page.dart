import 'package:smartflow/design_system/showcase/page/showcase_catalog_page.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_environment.dart';

/// 应用内的组件目录，主题及参数覆盖不写入用户设置。
class DesignSystemShowcasePage extends StatefulWidget {
  const DesignSystemShowcasePage({super.key});
  @override
  State<DesignSystemShowcasePage> createState() =>
      _DesignSystemShowcasePageState();
}

class _DesignSystemShowcasePageState extends State<DesignSystemShowcasePage> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _heroController = HeroController();
  var _environment = const ShowcaseEnvironment();

  void _showEnvironment(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ShowcaseEnvironmentControls(
        environment: _environment,
        appTheme: Theme.of(this.context),
        appMedia: MediaQuery.of(this.context),
        onChanged: (value) => setState(() => _environment = value),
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
    data: _environment.resolveTheme(Theme.of(context)),
    child: ShowcaseMediaQuery(
      data: _environment.resolveMedia(MediaQuery.of(context)),
      child: ScaffoldMessenger(
        child: NavigatorPopHandler<Object?>(
          onPopWithResult: (result) => _navigatorKey.currentState!.pop(result),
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
  );
}
