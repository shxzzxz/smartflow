import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';

void main() {
  testWidgets('reducing motion finishes the current banner tone immediately', (
    tester,
  ) async {
    Future<void> pump(AppStatusTone tone, {bool reduceMotion = false}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(disableAnimations: reduceMotion),
                child: AppStatusBanner(message: tone.name, tone: tone),
              ),
            ),
          ),
        );
    Decoration? background() => tester
        .widget<Container>(
          find
              .descendant(
                of: find.byType(AppStatusBanner),
                matching: find.byType(Container),
              )
              .first,
        )
        .decoration;
    await pump(AppStatusTone.success);
    final success = background();
    await pump(AppStatusTone.danger);
    await tester.pump(AppMotion.durationFast ~/ 3);
    final transition = background();
    expect(transition, isNot(success));
    await pump(AppStatusTone.danger, reduceMotion: true);
    expect(background(), isNot(transition));
    expect(find.text('danger'), findsOneWidget);
    await pump(AppStatusTone.success, reduceMotion: true);
    expect(background(), success);
  });
}
