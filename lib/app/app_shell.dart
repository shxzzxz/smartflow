import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../application/shared/app_settings_store.dart';
import '../design_system/token/component.dart';
import 'package:smartflow/design_system/design_system.dart';
import '../feature/home/view_model/home_view_model.dart';
import '../feature/shared/presentation/bottom_navigation_destinations.dart';
import '../feature/shared/theme/app_appearance_values.dart';
import '../feature/shared/view_model/app_settings_view_model.dart';

class AppShell extends ConsumerWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = GoRouterState.of(context).uri.path;
    final selected = bottomNavigationDestinations.firstWhere(
      (item) => path == item.value || path.startsWith('${item.value}/'),
      orElse: () => bottomNavigationDestinations.first,
    );
    final isHomeBatchMode =
        selected.value == '/' && ref.watch(homeBatchModeProvider);
    final settings =
        ref.watch(appSettingsViewModelProvider).value ?? const AppSettings();
    final showsBottomNavigation = !isHomeBatchMode;
    final usesFrostedSurface =
        showsBottomNavigation &&
        settings.bottomNavigationStyle == BottomNavigationStyle.frostedGlass;
    final shellMediaQuery = MediaQuery.of(context);
    final navigationLayout = showsBottomNavigation
        ? SfBottomNavigationLayout(
            contentInset: usesFrostedSurface
                ? AppComponentTokens.frostedNavigationBarClearance
                : AppComponentTokens.navigationBarHeight,
            floatingActionInset: usesFrostedSurface
                ? AppComponentTokens.frostedNavigationBarClearance
                : AppComponentTokens.navigationBarHeight,
          )
        : SfBottomNavigationLayout.none;
    final scopedBody = SfBottomNavigationLayoutScope(
      layout: navigationLayout,
      child: child,
    );

    return SfScaffold(
      extendBody: showsBottomNavigation,
      // Scaffold normally adds the bottom bar's height to the body inset. The
      // navigation always overlays the page, so keep only the system safe-area
      // inset and let the shell layout scope provide content clearance.
      body: showsBottomNavigation
          ? MediaQuery(data: shellMediaQuery, child: scopedBody)
          : scopedBody,
      bottomNavigationBar: !showsBottomNavigation
          ? null
          : SfBottomNavigationBar<String>(
              variant: AppAppearanceValues.navigationVariant(
                settings.bottomNavigationStyle,
              ),
              material: AppAppearanceValues.navigationMaterial(
                settings.bottomNavigationStyle,
              ),
              destinations: bottomNavigationDestinations,
              selected: selected.value,
              labelBehavior: settings.showBottomNavLabels
                  ? SfNavigationLabelBehavior.all
                  : SfNavigationLabelBehavior.none,
              onDestinationSelected: context.go,
            ),
    );
  }
}
