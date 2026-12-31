import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  testWidgets('renders line series with a shared legend', (tester) async {
    await tester.pumpWidget(
      _host(
        SfCartesianChart(
          data: SfCartesianChartData(
            axisPoints: const [
              SfChartAxisPoint(x: 0, label: '1日'),
              SfChartAxisPoint(x: 1, label: '2日'),
            ],
            series: const [
              SfChartSeries(
                label: '收入',
                color: Colors.green,
                points: [
                  SfChartPoint(x: 0, value: 10, formattedValue: '¥10'),
                  SfChartPoint(x: 1, value: 20, formattedValue: '¥20'),
                ],
              ),
              SfChartSeries(
                label: '支出',
                color: Colors.red,
                points: [
                  SfChartPoint(x: 0, value: 8, formattedValue: '¥8'),
                  SfChartPoint(x: 1, value: 12, formattedValue: '¥12'),
                ],
              ),
            ],
          ),
          variant: SfCartesianChartVariant.line,
          showLegend: true,
        ),
      ),
    );

    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('收入'), findsOneWidget);
    expect(find.text('支出'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('chart-legend-收入'))).height,
      32,
    );
    expect(
      tester
          .widget<LineChart>(find.byType(LineChart))
          .data
          .titlesData
          .leftTitles
          .sideTitles
          .reservedSize,
      lessThan(44),
    );

    await tester.tap(find.byKey(const ValueKey('chart-legend-收入')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<LineChart>(find.byType(LineChart)).data.lineBarsData,
      hasLength(1),
    );

    await tester.tap(find.byKey(const ValueKey('chart-legend-支出')));
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsNothing);
    expect(find.text('未选择数据系列'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('chart-legend-收入')));
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsOneWidget);
  });

  testWidgets('renders grouped bar series', (tester) async {
    await tester.pumpWidget(
      _host(
        SfCartesianChart(
          data: SfCartesianChartData(
            axisPoints: const [SfChartAxisPoint(x: 0, label: '周一')],
            series: const [
              SfChartSeries(
                label: '日均支出',
                color: Colors.red,
                points: [SfChartPoint(x: 0, value: 8, formattedValue: '¥8')],
              ),
            ],
          ),
          variant: SfCartesianChartVariant.bar,
        ),
      ),
    );

    expect(find.byType(BarChart), findsOneWidget);
  });

  testWidgets('hides line dots when the available width is too dense', (
    tester,
  ) async {
    SfCartesianChart chart() {
      return SfCartesianChart(
        data: SfCartesianChartData(
          axisPoints: [
            for (var index = 0; index < 40; index++)
              SfChartAxisPoint(x: index.toDouble(), label: '$index'),
          ],
          series: [
            SfChartSeries(
              label: '支出',
              color: Colors.red,
              points: [
                for (var index = 0; index < 40; index++)
                  SfChartPoint(
                    x: index.toDouble(),
                    value: index.toDouble(),
                    formattedValue: '$index',
                  ),
              ],
            ),
          ],
        ),
        variant: SfCartesianChartVariant.line,
      );
    }

    await tester.pumpWidget(_host(chart()));
    expect(
      tester
          .widget<LineChart>(find.byType(LineChart))
          .data
          .lineBarsData
          .single
          .dotData
          .show,
      isFalse,
    );

    await tester.pumpWidget(_host(chart(), width: 600));
    expect(
      tester
          .widget<LineChart>(find.byType(LineChart))
          .data
          .lineBarsData
          .single
          .dotData
          .show,
      isTrue,
    );
  });

  testWidgets('keeps the final x-axis label inside the chart bounds', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SfCartesianChart(
          data: SfCartesianChartData(
            axisPoints: const [
              SfChartAxisPoint(x: 0, label: '1/1'),
              SfChartAxisPoint(x: 1, label: '2026/1/2'),
            ],
            series: const [
              SfChartSeries(
                label: '支出',
                color: Colors.red,
                points: [
                  SfChartPoint(x: 0, value: 8, formattedValue: '¥8'),
                  SfChartPoint(x: 1, value: 10, formattedValue: '¥10'),
                ],
              ),
            ],
          ),
          variant: SfCartesianChartVariant.line,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final chartRect = tester.getRect(find.byType(SfCartesianChart));
    final labelRect = tester.getRect(find.text('2026/1/2'));
    expect(labelRect.right, lessThanOrEqualTo(chartRect.right));
  });

  testWidgets('uses the full tooltip label instead of the compact axis label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SfCartesianChart(
          data: const SfCartesianChartData(
            axisPoints: [
              SfChartAxisPoint(x: 0, label: '25/1', tooltipLabel: '2025年1月'),
            ],
            series: [
              SfChartSeries(
                label: '支出',
                color: Colors.red,
                points: [SfChartPoint(x: 0, value: 8, formattedValue: '¥8')],
              ),
            ],
          ),
          variant: SfCartesianChartVariant.bar,
          showSeriesLabelInTooltip: false,
        ),
      ),
    );

    final data = tester.widget<BarChart>(find.byType(BarChart)).data;
    final group = data.barGroups.single;
    final tooltip = data.barTouchData.touchTooltipData.getTooltipItem(
      group,
      0,
      group.barRods.single,
      0,
    );
    expect(tooltip?.text, '2025年1月\n');
  });

  testWidgets('toggles grouped bar series from the legend', (tester) async {
    await tester.pumpWidget(
      _host(
        SfCartesianChart(
          data: SfCartesianChartData(
            axisPoints: const [SfChartAxisPoint(x: 0, label: '1日')],
            series: const [
              SfChartSeries(
                label: '收入',
                color: Colors.green,
                points: [SfChartPoint(x: 0, value: 10, formattedValue: '¥10')],
              ),
              SfChartSeries(
                label: '支出',
                color: Colors.red,
                points: [SfChartPoint(x: 0, value: 8, formattedValue: '¥8')],
              ),
            ],
          ),
          variant: SfCartesianChartVariant.bar,
          showLegend: true,
        ),
      ),
    );

    expect(
      tester
          .widget<BarChart>(find.byType(BarChart))
          .data
          .barGroups
          .single
          .barRods,
      hasLength(2),
    );
    await tester.tap(find.byKey(const ValueKey('chart-legend-支出')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<BarChart>(find.byType(BarChart))
          .data
          .barGroups
          .single
          .barRods,
      hasLength(1),
    );

    await tester.pumpWidget(
      _host(
        SfCartesianChart(
          data: SfCartesianChartData(
            axisPoints: const [SfChartAxisPoint(x: 0, label: '1日')],
            series: const [
              SfChartSeries(
                label: '收入',
                color: Colors.green,
                points: [SfChartPoint(x: 0, value: 10, formattedValue: '¥10')],
              ),
              SfChartSeries(
                label: '支出',
                color: Colors.red,
                points: [SfChartPoint(x: 0, value: 8, formattedValue: '¥8')],
              ),
            ],
          ),
          variant: SfCartesianChartVariant.line,
          showLegend: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<LineChart>(find.byType(LineChart)).data.lineBarsData,
      hasLength(1),
    );
  });

  testWidgets('renders a stable empty state when no chart data exists', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SfCartesianChart(
          data: SfCartesianChartData(axisPoints: [], series: []),
          variant: SfCartesianChartVariant.line,
          emptyMessage: '暂无趋势',
        ),
      ),
    );

    expect(find.text('暂无趋势'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
  });

  testWidgets('renders donut slices and center summary', (tester) async {
    await tester.pumpWidget(
      _host(
        const SfCircularChart(
          height: 240,
          slices: [
            SfChartSlice(
              label: '餐饮',
              value: 60,
              formattedValue: '¥60',
              color: Colors.red,
            ),
            SfChartSlice(
              label: '交通',
              value: 40,
              formattedValue: '¥40',
              color: Colors.blue,
            ),
          ],
          center: Column(
            mainAxisSize: MainAxisSize.min,
            children: [Text('总支出'), Text('¥100')],
          ),
        ),
      ),
    );

    expect(find.byType(PieChart), findsOneWidget);
    expect(tester.getSize(find.byType(SfCircularChart)).height, 240);
    expect(find.text('总支出'), findsOneWidget);
    expect(find.text('¥100'), findsOneWidget);
  });
  testWidgets(
    'horizontal stacks accumulate each sign and preserve full tooltip labels',
    (tester) async {
      final chart = SfCartesianChart(
        variant: SfCartesianChartVariant.bar,
        direction: Axis.horizontal,
        stacked: true,
        showLegend: true,
        data: SfCartesianChartData(
          axisPoints: const [
            SfChartAxisPoint(x: 7, label: '七月', tooltipLabel: '2026年7月'),
          ],
          series: [
            for (final value in [15, -10, 12, -3])
              SfChartSeries(
                label: '系列$value',
                color: Colors.blue,
                points: [
                  SfChartPoint(
                    x: 7,
                    value: value.toDouble(),
                    formattedValue: '$value',
                  ),
                ],
              ),
          ],
        ),
      );
      await tester.pumpWidget(_host(chart, width: 260));
      await tester.pumpAndSettle();
      BarChartData data() =>
          tester.widget<BarChart>(find.byType(BarChart)).data;
      final group = data().barGroups.single;
      expect(data().rotationQuarterTurns, 1);
      expect(data().maxY, greaterThanOrEqualTo(27));
      expect(data().minY, lessThanOrEqualTo(-13));
      expect(group.groupVertically, isTrue);
      expect(group.barRods.map((r) => r.toY), [27, -13]);
      expect(group.barRods.first.rodStackItems.last.fromY, 15);
      final tooltip = data().barTouchData.touchTooltipData.getTooltipItem(
        group,
        0,
        group.barRods.first,
        0,
      );
      expect(tooltip?.text, '2026年7月\n');
      await tester.tap(find.text('系列15'));
      await tester.pumpAndSettle();
      expect(data().barGroups.single.barRods.first.toY, 12);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'slice taps and legend selection survive reordering and clear on removal',
    (tester) async {
      const first = SfChartSlice(
        id: 1,
        label: 'A',
        value: 60,
        formattedValue: '60%',
        color: Colors.red,
      );
      const second = SfChartSlice(
        id: 2,
        label: 'B',
        value: 40,
        formattedValue: '40%',
        color: Colors.blue,
      );
      const zero = SfChartSlice(
        id: 3,
        label: 'C',
        value: 0,
        formattedValue: '0%',
        color: Colors.grey,
      );
      final changes = <Object?>[];
      Future<void> pump(List<SfChartSlice> slices) async {
        await tester.pumpWidget(
          _host(
            SfCircularChart(
              slices: slices,
              showLegend: true,
              center: const Text('汇总'),
              onSelectionChanged: (slice) => changes.add(slice?.id),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pump([zero, first, second]);
      await tester.tapAt(
        tester.getCenter(find.byType(PieChart)) + const Offset(65, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('60%'), findsOneWidget);
      await pump([second, first]);
      expect(find.text('60%'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<Object>(1)));
      await tester.pumpAndSettle();
      expect(find.text('汇总'), findsOneWidget);
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      expect(find.text('40%'), findsOneWidget);
      await pump([first]);
      expect(find.text('汇总'), findsOneWidget);
      await pump([zero]);
      expect(find.byType(SfStateView), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
      expect(changes, [1, null, 2]);
    },
  );

  testWidgets('keeps the expand action hidden by default', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: const SfCard(
            title: '预算趋势',
            child: SfCartesianChart(
              data: SfCartesianChartData(axisPoints: [], series: []),
            ),
          ),
        ),
      ),
    );

    expect(find.byTooltip('横屏查看预算趋势'), findsNothing);
  });

  testWidgets('opens a chart above the app shell without navigation chrome', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final orientationCalls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          orientationCalls.add(call);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          bottomNavigationBar: const SizedBox(
            key: ValueKey('app-navigation'),
            height: 64,
          ),
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => SfCard(
                title: '预算趋势',
                child: SfCartesianChart(
                  data: const SfCartesianChartData(axisPoints: [], series: []),
                  emptyMessage: '竖屏图表',
                  fullscreenTitle: '预算趋势',
                  fullscreenBuilder: (_) => const Text('横屏图表'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    final expandButton = find.byKey(const ValueKey('chart-expand-预算趋势'));
    expect(find.byTooltip('横屏查看预算趋势'), findsOneWidget);
    expect(tester.getSize(expandButton).height, 44);
    expect(
      tester.getTopLeft(expandButton).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.byType(SfStateView)).dy),
    );
    expect(
      tester
          .widget<Icon>(
            find.descendant(of: expandButton, matching: find.byType(Icon)),
          )
          .size,
      18,
    );

    await tester.tap(expandButton);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpAndSettle();

    expect(find.textContaining('横屏图表'), findsOneWidget);
    expect(find.byKey(const ValueKey('app-navigation')), findsNothing);
    expect(find.text('预算趋势'), findsNothing);
    expect(find.byTooltip('返回'), findsNothing);
    expect(tester.takeException(), isNull);
    expect(orientationCalls.last.arguments, [
      'DeviceOrientation.landscapeLeft',
      'DeviceOrientation.landscapeRight',
    ]);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();
    expect(find.text('竖屏图表'), findsOneWidget);
    expect(orientationCalls.last.arguments, ['DeviceOrientation.portraitUp']);
  });
}

Widget _host(Widget child, {double width = 360}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}
