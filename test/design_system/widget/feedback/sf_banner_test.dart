import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/widget/surface/surface_material/sf_surface_material.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  testWidgets('reducing motion finishes the current banner tone immediately', (
    tester,
  ) async {
    Future<void> pump(SfStatusTone tone, {bool reduceMotion = false}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(disableAnimations: reduceMotion),
                child: SfBanner(message: tone.name, tone: tone),
              ),
            ),
          ),
        );
    Color background() =>
        tester.widget<SfSurfaceLayer>(find.byType(SfSurfaceLayer)).color;
    await pump(SfStatusTone.success);
    final success = background();
    await pump(SfStatusTone.danger);
    await tester.pump();
    await tester.pump(AppMotion.durationFast ~/ 3);
    final transition = background();
    expect(transition, isNot(success));
    await pump(SfStatusTone.danger, reduceMotion: true);
    expect(background(), isNot(transition));
    expect(find.text('danger'), findsOneWidget);
    await pump(SfStatusTone.success, reduceMotion: true);
    expect(background(), success);
  });
}
