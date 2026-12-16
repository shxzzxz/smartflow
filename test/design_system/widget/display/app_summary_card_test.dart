import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/widget/display/app_summary_card.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/design_system/widget/display/app_metric.dart';

void main() {
  testWidgets('surface style renders black text content in an AppSurface', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const AppSummaryCard(
          title: '2026年07月账单',
          trailing: Text('已出账'),
          mainItems: [
            AppSummaryItem(label: '账单总额', value: '100.00'),
            AppSummaryItem(label: '待还金额', value: '80.00'),
          ],
          supportingItems: [
            AppSummaryItem(
              label: '',
              value: '窗口覆盖 2026-06-05 至 2026-07-04',
              span: 2,
            ),
          ],
        ),
      ),
    );

    expect(find.byType(AppSurface), findsOneWidget);
    expect(find.text('2026年07月账单'), findsOneWidget);
    expect(find.text('账单总额'), findsOneWidget);
    expect(find.text('待还金额'), findsOneWidget);
    expect(find.textContaining('窗口覆盖 2026-06-05'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('accent style renders without an AppSurface', (tester) async {
    await tester.pumpWidget(
      _app(
        const AppSummaryCard(
          title: '测试账户',
          mainItems: [
            AppSummaryItem(label: '总欠款', value: '100.00'),
            AppSummaryItem(label: '账单欠款', value: '60.00'),
            AppSummaryItem(label: '未归属欠款', value: '40.00'),
          ],
          supportingItems: [
            AppSummaryItem(label: '出账日', value: '每月05日'),
            AppSummaryItem(label: '还款日', value: '每月25日'),
          ],
          variant: AppSummaryCardVariant.accent,
        ),
      ),
    );

    expect(find.byType(AppSurface), findsNothing);
    expect(find.text('测试账户'), findsOneWidget);
    expect(find.text('总欠款'), findsOneWidget);
    expect(find.text('未归属欠款'), findsOneWidget);
    expect(find.text('出账日 每月05日'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('preserves title, metric, and supporting text hierarchy', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const AppSummaryCard(
          title: '账单',
          mainItems: [AppSummaryItem(label: '账单总额', value: '100.00')],
          supportingItems: [AppSummaryItem(label: '起始日', value: '2026-07-01')],
        ),
      ),
    );

    final title = tester.widget<Text>(find.text('账单'));
    final label = tester.widget<Text>(find.text('账单总额'));
    final value = tester.widget<Text>(find.text('100.00'));
    final supporting = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText() == '起始日 2026-07-01',
      ),
    );
    expect(title.style!.fontSize, greaterThan(label.style!.fontSize!));
    expect(value.style!.fontSize, greaterThan(title.style!.fontSize!));
    expect(supporting.text.toPlainText(), '起始日 2026-07-01');
    expect(find.byType(AppSurface), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final style in AppSummaryCardVariant.values) {
    testWidgets('text metrics wrap at phone width with large text ($style)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AppSummaryCard(
                  title: '家庭保障信息',
                  mainItems: const [
                    AppSummaryItem(
                      label: '被保人',
                      value: '张一、张二、张三',
                      maxLines: 2,
                    ),
                    AppSummaryItem(label: '保障期限至', value: '2026/12/31'),
                    AppSummaryItem(label: '保额', value: '100 万'),
                  ],
                  supportingItems: const [],
                  variant: style,
                ),
              ),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.text('张一、张二、张三')).height,
        greaterThan(tester.getSize(find.text('100 万')).height),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('reduces columns before shrinking precise values', (
    tester,
  ) async {
    Future<void> pump(double width, double scale) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: SizedBox(
              width: width,
              child: const AppSummaryCard(
                title: '概览',
                mainItems: [
                  AppSummaryItem(label: '第一项', value: '123456.78'),
                  AppSummaryItem(label: '第二项', value: '200.00'),
                  AppSummaryItem(label: '第三项', value: '300.00'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await pump(600, 1);
    final metrics = find.byType(AppMetric);
    expect(
      tester.getTopLeft(metrics.at(0)).dy,
      tester.getTopLeft(metrics.at(2)).dy,
    );
    await pump(320, 2);
    expect(
      tester.getTopLeft(metrics.at(1)).dy,
      greaterThan(tester.getTopLeft(metrics.at(0)).dy),
    );
    expect(
      tester.getTopLeft(metrics.at(2)).dy,
      greaterThan(tester.getTopLeft(metrics.at(1)).dy),
    );
    expect(find.text('123456.78'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps values readable on an accent background', (tester) async {
    final theme = AppTheme.light();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: AppSummaryCard(
            title: '概览',
            variant: AppSummaryCardVariant.accent,
            trailing: const Text('附加信息'),
            mainItems: [
              AppSummaryItem(
                label: '主要信息',
                value: '128',
                valueColor: theme.colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
    final value = tester.widget<Text>(find.text('128'));
    expect(value.style!.color, theme.colorScheme.onPrimary);
    expect(
      DefaultTextStyle.of(tester.element(find.text('附加信息'))).style.color,
      theme.colorScheme.onPrimary,
    );
    expect(tester.takeException(), isNull);
  });
}

Widget _app(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}
