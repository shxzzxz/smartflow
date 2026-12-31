import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/application/shared/app_appearance_settings.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_appearance_theme.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/feature/shared/theme/finance_theme.dart';
import 'package:smartflow/showcase/showcase_page.dart';
import 'package:smartflow/showcase/catalog/showcase_catalog.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';
import 'package:smartflow/showcase/page/showcase_detail_page.dart';
import 'package:smartflow/showcase/framework/showcase_environment.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_row.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BusinessIconRegistry registry;
  setUpAll(() async => registry = await BusinessIconRegistry.load(rootBundle));

  test('registers unique component families in populated categories', () {
    expect(showcaseCategoryGroups, [
      '设计基础',
      '基础控件',
      '弹出与反馈',
      '输入',
      '页面结构',
      '业务组件',
      '功能组合',
    ]);
    expect(
      showcaseCategoryEntries.map((category) => category.group).toSet(),
      orderedEquals(showcaseCategoryGroups),
    );
    expect(
      showcaseCategoryEntries
          .where((category) => category.group == '功能组合')
          .map((category) => category.id),
      unorderedEquals(['credit', 'insurance']),
    );
    expect(
      showcaseExamples.where((e) => e.category == '表面与卡片').map((e) => e.id),
      ['surface', 'card', 'summaryCard'],
    );
    expect(
      showcaseExamples.where((e) => e.category == '基础展示').map((e) => e.id),
      ['labels', 'metric', 'rollingNumber'],
    );
    expect(
      showcaseExamples.where((e) => e.category == '按钮').map((e) => e.id),
      unorderedEquals([
        'buttons',
        'iconButton',
        'floatingActionButton',
        'segmentedControl',
      ]),
    );
    expect(
      showcaseExamples.where((e) => e.category == '页面导航').map((e) => e.id),
      ['topAppBar', 'bottomNavigation', 'tabBar', 'periodNavigator'],
    );
    expect(showcaseExamples.where((e) => e.category == '表单').map((e) => e.id), [
      'formSection',
      'formItem',
      'textField',
      'selectField',
      'searchField',
    ]);
    expect(
      showcaseExamples.singleWhere((e) => e.id == 'swipeAction').category,
      '列表与分组',
    );
    expect(
      showcaseExamples.map((example) => example.id).toSet(),
      hasLength(showcaseExamples.length),
    );
    expect(
      showcaseExamples.map((example) => example.category).toSet(),
      unorderedEquals(
        showcaseCategoryEntries.map((category) => category.title),
      ),
    );
    expect(
      showcaseCategoryEntries.map((category) => category.id).toSet(),
      hasLength(showcaseCategoryEntries.length),
    );
    expect(
      showcaseExamples.any((example) => example.id == 'emptyTransaction'),
      isFalse,
    );
    expect(
      showcaseExamples
          .singleWhere((example) => example.id == 'treeSelect')
          .category,
      '选择器',
    );
    expect(
      showcaseExamples
          .singleWhere((example) => example.id == 'categoryTreeSelect')
          .category,
      '业务对象选择',
    );
  });

  Future<void> pump(
    WidgetTester tester, {
    TextScaler scaler = TextScaler.noScaling,
    ThemeMode mode = ThemeMode.light,
    AppAppearanceSettings appearance = const AppAppearanceSettings(),
  }) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: SmartFlowTheme.light(appearance: appearance),
        darkTheme: SmartFlowTheme.dark(appearance: appearance),
        themeMode: mode,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: child!,
        ),
        home: BusinessIconScope(
          registry: registry,
          child: ShowcasePage(appearance: appearance),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String id) async {
    if (find.byType(ShowcaseDetailPage).evaluate().isNotEmpty) {
      Navigator.of(tester.element(find.byType(ShowcaseDetailPage))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
    }
    final example = showcaseExamples.singleWhere((example) => example.id == id);
    await tester.enterText(find.byType(SearchBar), example.title);
    await tester.pump();
    final entry = find.byKey(ValueKey('showcase-entry-$id'));
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(entry);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  Future<void> choose<T>(WidgetTester tester, String key, String label) async {
    final dropdown = find.byKey(ValueKey(key));
    await tester.ensureVisible(dropdown);
    await tester.pump();
    await tester.tap(dropdown);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    await tester.tap(find.widgetWithText(MenuItemButton, label));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  Future<void> tapVisible(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('chart previews switch variants, control series and reset', (
    tester,
  ) async {
    await pump(
      tester,
      mode: ThemeMode.dark,
      scaler: const TextScaler.linear(1.3),
    );
    await open(tester, 'cartesianChart');
    final chart = find.byKey(const ValueKey('playground-cartesian'));
    await choose<SfCartesianChartVariant>(tester, 'chart-variant', '柱状图');
    expect(
      tester.widget<SfCartesianChart>(chart).variant,
      SfCartesianChartVariant.bar,
    );
    await tester.tap(find.byTooltip('恢复默认'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SfCartesianChart>(chart).variant,
      SfCartesianChartVariant.line,
    );
    await open(tester, 'circularChart');
    await choose<SfCircularChartVariant>(tester, 'circular-variant', '饼图');
    expect(
      tester
          .widget<SfCircularChart>(
            find.byKey(const ValueKey('playground-circular')),
          )
          .variant,
      SfCircularChartVariant.pie,
    );
    await open(tester, 'chartLegend');
    await tapVisible(tester, find.byKey(const ValueKey('legend-系列一')));
    expect(
      tester
          .widget<SfCartesianChart>(find.byKey(const ValueKey('legend-chart')))
          .data
          .series,
      hasLength(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'header reset restores both chip parameters and the sample filter',
    (tester) async {
      await pump(tester, mode: ThemeMode.dark);
      await open(tester, 'choiceChips');
      final preview = find.byKey(const ValueKey('playground-chips'));
      SfChipGroup<int> chips() => tester.widget(preview);
      await tapVisible(tester, find.text('多色光晕'));
      expect(chips().selected, 2);
      await choose<SfChipLayout>(
        tester,
        'playground-chip-layout',
        'equalWidth',
      );
      expect(chips().layout, SfChipLayout.equalWidth);
      await tapVisible(tester, find.text('可用'));
      expect(chips().enabled, isFalse);
      await tapVisible(tester, find.text('医疗险'));
      final filter = find.byType(SfChipGroup<int?>);
      expect(tester.widget<SfChipGroup<int?>>(filter).selected, 0);
      expect(find.text('恢复默认'), findsNothing);
      await tester.tap(find.byTooltip('恢复默认'));
      await tester.pumpAndSettle();
      expect(chips().layout, SfChipLayout.wrap);
      expect(chips().enabled, isTrue);
      expect(chips().selected, 0);
      expect(tester.widget<SfChipGroup<int?>>(filter).selected, isNull);
    },
  );

  testWidgets('money samples reset independently of the preview environment', (
    tester,
  ) async {
    await pump(tester);
    await open(tester, 'moneyText');
    final preview = find.byKey(const ValueKey('playground-money'));
    Finder amount(String text) =>
        find.descendant(of: preview, matching: find.text(text));
    expect(amount('+1280.00 CNY'), findsOneWidget);
    await tapVisible(tester, find.text('显示正号'));
    expect(amount('1280.00 CNY'), findsOneWidget);
    await choose(tester, 'money-sample', '美元负值');
    expect(amount('-68.50 USD'), findsOneWidget);
    await choose(tester, 'money-sample', '人民币零值');
    expect(amount('0.00 CNY'), findsOneWidget);
    await choose(tester, 'money-sample', '日元大额');
    await tapVisible(tester, find.text('显示币种'));
    expect(amount('123456789'), findsOneWidget);

    await tester.tap(find.byTooltip('预览环境'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('显示属性名'));
    await choose(tester, 'showcase-theme-mode', '暗色');
    await choose(tester, 'showcase-primary-color', '绿色');
    await choose(tester, 'showcase-text-scale', '1.5×');
    Navigator.of(
      tester.element(find.byType(ShowcaseEnvironmentControls)),
    ).pop();
    await tester.pumpAndSettle();
    expect(amount('123456789'), findsOneWidget);
    expect(find.text('showSign'), findsOneWidget);
    await tester.tap(find.byTooltip('恢复默认'));
    await tester.pumpAndSettle();
    expect(amount('+1280.00 CNY'), findsOneWidget);
    expect(find.text('showSign'), findsOneWidget);
    final context = tester.element(preview);
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(
      Theme.of(context).colorScheme.primary,
      SmartFlowTheme.light().extension<AppThemeExtension>()!.success,
    );
    expect(MediaQuery.textScalerOf(context).scale(20), 30);
  });

  testWidgets('transaction actions and selections stay local to each preview', (
    tester,
  ) async {
    await pump(tester);
    await open(tester, 'transactionRows');
    final row = find.byKey(const ValueKey('playground-transaction-row'));
    final checkbox = find.descendant(
      of: row,
      matching: find.byType(SfCheckbox),
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('查看详情 · 餐饮'), findsOneWidget);
    await tester.drag(row, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('快捷编辑 · 餐饮'), findsOneWidget);
    await tapVisible(tester, find.text('批量选择'));
    await tapVisible(tester, row);
    expect(tester.widget<SfCheckbox>(checkbox).value, isTrue);
    await tapVisible(tester, checkbox);
    expect(tester.widget<TransactionRow>(row).presentation.selected, isFalse);
    await choose(tester, 'transaction-sample', '大额支出');
    expect(
      tester.widget<TransactionRow>(row).presentation.supportingText,
      isNotNull,
    );
    final fixed = find.byKey(const ValueKey('showcase-fixed-transactionRows'));
    await tapVisible(
      tester,
      find.descendant(of: fixed, matching: find.byType(SfCheckbox)).first,
    );
    expect(find.text('批量选择 · 已选 0 笔'), findsOneWidget);
    await tester.tap(find.byTooltip('恢复默认'));
    await tester.pumpAndSettle();
    expect(checkbox, findsNothing);
    expect(tester.widget<TransactionRow>(row).presentation.title, '餐饮');
    expect(find.text('批量选择 · 已选 1 笔'), findsOneWidget);
  });

  testWidgets('bottom navigation uses local mock destinations', (tester) async {
    await pump(tester);
    await open(tester, 'bottomNavigation');
    expect(find.text('发现'), findsOneWidget);
    expect(find.text('消息'), findsOneWidget);
    expect(find.byIcon(RemixIcons.compass_3_fill), findsOneWidget);
    await tester.tap(find.text('收藏'));
    await tester.pumpAndSettle();
    expect(find.byIcon(RemixIcons.star_fill), findsOneWidget);
    expect(find.byIcon(RemixIcons.compass_3_line), findsOneWidget);
    expect(find.byType(ShowcaseDetailPage), findsOneWidget);
  });

  testWidgets(
    'opens every registered preview without eagerly mounting previews in the catalog',
    (tester) async {
      await pump(tester);
      expect(find.byType(SfButton), findsNothing);
      for (final example in showcaseExamples) {
        await open(tester, example.id);
        expect(
          find.byType(ShowcaseDetailPage),
          findsOneWidget,
          reason: example.id,
        );
        expect(tester.takeException(), isNull, reason: example.id);
      }
    },
  );

  testWidgets(
    'returns to the same search and scroll position from a component detail',
    (tester) async {
      await pump(tester);
      await tester.enterText(find.byType(SearchBar), '表单');
      await tester.pump();
      final entry = find.byKey(const ValueKey('showcase-entry-selectField'));
      await tester.ensureVisible(entry);
      await tester.pump();
      final position = tester.getTopLeft(entry);
      await tester.tap(entry);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      await tester.tap(find.byTooltip('返回').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(
        tester.widget<SearchBar>(find.byType(SearchBar)).controller!.text,
        '表单',
      );
      expect(tester.getTopLeft(entry).dy, closeTo(position.dy, 1));
    },
  );

  testWidgets('drives card variants and restores the selected parameters', (
    tester,
  ) async {
    await pump(tester);
    await open(tester, 'card');
    await choose<SfCardVariant>(tester, 'playground-variant', '描边');
    expect(
      tester
          .widget<SfCard>(find.byKey(const ValueKey('playground-card')))
          .variant,
      SfCardVariant.outlined,
    );
    await tester.tap(find.byTooltip('恢复默认'));
    await tester.pump();
    expect(
      tester
          .widget<SfCard>(find.byKey(const ValueKey('playground-card')))
          .variant,
      SfCardVariant.filled,
    );
  });

  testWidgets('updates the content label variant and restores its defaults', (
    tester,
  ) async {
    await pump(tester);
    await open(tester, 'labels');
    await tester.tap(find.widgetWithText(Tab, '外观'));
    await tester.pumpAndSettle();
    await choose<SfLabelVariant>(tester, 'label-variant', '描边');
    final label = find.byKey(const ValueKey('playground-label'));
    expect(tester.widget<SfLabel>(label).variant, SfLabelVariant.outlined);
    await tester.tap(find.byTooltip('恢复默认'));
    await tester.pumpAndSettle();
    expect(tester.widget<SfLabel>(label).variant, SfLabelVariant.tonal);
  });

  testWidgets(
    'the metric stepper changes the live count in both directions and resets',
    (tester) async {
      await pump(tester);
      await open(tester, 'metric');
      final liveNumber = find.descendant(
        of: find.byType(ShowcaseTabbedPlayground),
        matching: find.byType(SfRollingNumber),
      );
      num count() => tester.widget<SfRollingNumber>(liveNumber).value;
      expect(count(), 128);
      await tapVisible(tester, find.byIcon(Icons.remove_rounded));
      expect(count(), 127);
      await tapVisible(tester, find.byIcon(Icons.add_rounded));
      await tapVisible(tester, find.byIcon(Icons.add_rounded));
      expect(count(), 129);
      await tapVisible(tester, find.byTooltip('恢复默认'));
      expect(count(), 128);
      expect(tester.widget<SfStepper>(find.byType(SfStepper)).value, 128);
    },
  );

  testWidgets(
    'the stepper playground changes the step and resets the preview',
    (tester) async {
      await pump(tester);
      await open(tester, 'stepper');
      final preview = find.byWidgetPredicate(
        (w) => w is SfStepper && w.semanticLabel == '数值',
      );
      final step = find.widgetWithText(SfListItem, '步长');
      final add = find.byIcon(Icons.add_rounded);
      await tapVisible(tester, find.descendant(of: step, matching: add));
      expect(tester.widget<SfStepper>(preview).step, 2);
      await tapVisible(tester, find.descendant(of: preview, matching: add));
      expect(tester.widget<SfStepper>(preview).value, 7);
      await tapVisible(tester, find.byTooltip('恢复默认'));
      expect(tester.widget<SfStepper>(preview).value, 5);
      expect(tester.widget<SfStepper>(preview).step, 1);
    },
  );

  testWidgets('plays and resets the rolling number preview without a footer', (
    tester,
  ) async {
    await pump(tester);
    await open(tester, 'rollingNumber');
    final example = showcaseExamples.singleWhere(
      (e) => e.id == 'rollingNumber',
    );
    final liveNumber = find.descendant(
      of: find.byType(ShowcaseTabbedPlayground),
      matching: find.byType(SfRollingNumber),
    );
    num value() => tester.widget<SfRollingNumber>(liveNumber).value;
    expect(value(), 999);
    await tapVisible(tester, find.widgetWithText(SfButton, '+1'));
    expect(value(), 1000);
    await tester.tap(find.widgetWithText(SfButton, '连续变化'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(value(), greaterThan(1000));
    await tester.tap(find.widgetWithText(SfButton, '停止'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(Tab, '动效'));
    expect(find.text('动画效果'), findsOneWidget);
    expect(find.text(example.description), findsNothing);
    await tester.tap(find.byTooltip('恢复默认'));
    await tester.pumpAndSettle();
    expect(value(), 999);
  });

  testWidgets(
    'keeps category search and both browsing positions when returning through three levels',
    (tester) async {
      await pump(tester);
      final category = find.byKey(const ValueKey('showcase-category-credit'));
      await tester.scrollUntilVisible(
        category,
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      final categoryPosition = tester.getTopLeft(category);
      await tester.tap(category);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(SearchBar), '贷款');
      await tester.pump();
      final entry = find.byKey(
        const ValueKey('showcase-entry-installmentSummary'),
      );
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      final entryPosition = tester.getTopLeft(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester.widget<SearchBar>(find.byType(SearchBar)).controller!.text,
        '贷款',
      );
      expect(tester.getTopLeft(entry).dy, closeTo(entryPosition.dy, 1));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(category).dy, closeTo(categoryPosition.dy, 1));
      expect(find.text('搜索组件'), findsOneWidget);
    },
  );

  testWidgets(
    'previews the card first and updates its radius through the slider',
    (tester) async {
      await pump(tester);
      await open(tester, 'surface');
      final card = find.byKey(const ValueKey('playground-surface'));
      final slider = find.byKey(const ValueKey('playground-radius'));
      expect(card.hitTestable(), findsOneWidget);
      expect(slider.hitTestable(), findsOneWidget);
      expect(find.byType(SfSelectMenu<SfSurfaceFinish>), findsOneWidget);
      final cardElement = tester.element(card);
      final before = tester.widget<SfSurface>(card).style.radius;
      await tester.drag(slider, const Offset(70, 0));
      await tester.pumpAndSettle();
      final after = tester.widget<SfSurface>(card).style.radius;
      expect(after, greaterThan(before));
      expect(tester.element(card), same(cardElement));
      expect(find.text('${after.round()} dp'), findsOneWidget);
      expect(
        tester.getTopLeft(card).dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('showcase-fixed-surface')))
              .dy,
        ),
      );
      await tester.tap(find.byTooltip('恢复默认'));
      await tester.pumpAndSettle();
      expect(tester.widget<SfSurface>(card).style.radius, before);
    },
  );

  testWidgets(
    'button tabs share the preview and scroll away with the parameters',
    (tester) async {
      await pump(tester);
      await open(tester, 'buttons');
      final button = find.byKey(const ValueKey('playground-button'));
      final preview = tester.element(button);
      ShowcaseBackground background() => tester
          .widget<ShowcaseStage>(
            find.ancestor(of: button, matching: find.byType(ShowcaseStage)),
          )
          .background;
      expect(background(), ShowcaseBackground.dots);
      expect(find.byType(Tab), findsNWidgets(3));
      expect(find.text('恢复默认'), findsNothing);
      expect(find.byType(ExpansionTile), findsNothing);
      expect(find.text('材质效果'), findsNothing);
      await choose<SfButtonPreset>(tester, 'button-style', '透明');
      expect(background(), ShowcaseBackground.accent);
      await choose<SfButtonPreset>(tester, 'button-style', '主要');
      expect(background(), ShowcaseBackground.dots);
      await choose<SfButtonPreset>(tester, 'button-style', '透明');
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(find.text('外观'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('样式'), findsNothing);
      expect(find.text('预览背景'), findsOneWidget);
      expect(find.text('模糊强度'), findsNothing);
      expect(find.text('style.material'), findsNothing);
      expect(find.byType(SfSlider), findsNothing);
      expect(
        find.descendant(of: button, matching: find.byType(BackdropFilter)),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(SfListItem, '背景模糊'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.descendant(of: button, matching: find.byType(BackdropFilter)),
        findsNothing,
      );
      for (final (tab, label) in const [
        ('交互', '按压缩放'),
        ('常用', '透明'),
        ('外观', '材质效果'),
      ]) {
        await tester.tap(find.text(tab));
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.widgetWithText(ShowcasePlayground, label),
          findsOneWidget,
          reason: tab,
        );
        expect(tester.element(button), same(preview));
      }
      expect(tester.widget<SfButton>(button).style?.materialBackdrop, isFalse);
      expect(button.hitTestable(), findsOneWidget);
      await tester.drag(find.text('材质效果'), const Offset(0, -250));
      await tester.pump(const Duration(milliseconds: 400));
      expect(button.hitTestable(), findsNothing);
      await tester.tap(find.widgetWithText(SfListItem, '背景模糊'));
      await tester.pump();
      expect(tester.widget<SfButton>(button).style?.materialBackdrop, isTrue);
      await tester.tap(find.byTooltip('恢复默认'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('样式'), findsOneWidget);
      expect(
        tester.widget<SfButton>(button).style?.preset,
        SfButtonPreset.primary,
      );
    },
  );

  testWidgets(
    'list group shares the button preview controls and resets its sample',
    (tester) async {
      await pump(tester);
      await open(tester, 'listSection');
      final preview = find.byKey(const ValueKey('playground-list-section'));
      final element = tester.element(preview);
      final stage = find.ancestor(
        of: preview,
        matching: find.byType(ShowcaseStage),
      );
      ShowcaseBackground background() =>
          tester.widget<ShowcaseStage>(stage).background;
      final withinPreview = find.descendant(
        of: preview,
        matching: find.byType(SfListSection),
      );
      SfListSection section() => tester.widget(withinPreview);
      final tab = find.byType(Tab);
      expect(tab, findsNWidgets(3));
      expect(background(), ShowcaseBackground.dots);
      await choose<int>(tester, 'list-section-count', '两行');
      expect(section().children, hasLength(2));
      await tapVisible(tester, find.widgetWithText(Tab, '外观'));
      await choose<SfSurfaceFinish>(tester, 'list-section-material', '玻璃');
      expect(background(), ShowcaseBackground.landscape);
      final blur = find.descendant(
        of: preview,
        matching: find.byType(BackdropFilter),
      );
      expect(blur, findsOneWidget);
      await tapVisible(tester, find.widgetWithText(SfListItem, '背景模糊'));
      expect(blur, findsNothing);
      await choose<ShowcaseBackground>(
        tester,
        'showcase-stage-background',
        '纯色',
      );
      expect(background(), ShowcaseBackground.card);
      await tapVisible(tester, find.widgetWithText(Tab, '交互'));
      await tapVisible(tester, find.widgetWithText(SfListItem, '展开'));
      expect(section().expanded, isFalse);
      expect(tester.element(preview), same(element));
      await tapVisible(tester, find.byTooltip('恢复默认'));
      expect(background(), ShowcaseBackground.dots);
      expect(section().style.material, SfSurfaceFinish.auto);
      expect(section().expanded, isTrue);
      expect(section().children, hasLength(3));
      expect(find.text('行数'), findsOneWidget);
    },
  );

  testWidgets('swipe playground shows action width only for the reveal mode', (
    tester,
  ) async {
    await pump(tester);
    await open(tester, 'swipeAction');
    final appearance = find.widgetWithText(Tab, '外观');
    await tapVisible(tester, appearance);
    expect(find.text('展开按钮宽度'), findsNothing);
    await tapVisible(tester, find.widgetWithText(Tab, '常用'));
    await choose<SfSwipeActionMode>(tester, 'swipe-mode', '展开操作');
    await tapVisible(tester, appearance);
    expect(find.text('展开按钮宽度'), findsOneWidget);
    final preview = find.byKey(const ValueKey('playground-swipe'));
    final swipe = find.descendant(
      of: preview,
      matching: find.byType(SfSwipeAction),
    );
    expect(tester.widget<SfSwipeAction>(swipe).mode, SfSwipeActionMode.reveal);
  });

  testWidgets(
    'keeps loading and disabled previews from triggering actions and resets fixture state',
    (tester) async {
      await pump(tester);
      await open(tester, 'buttons');
      final button = find.byKey(const ValueKey('playground-button'));
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
      expect(find.text('已触发操作'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      SfSnackBar.dismiss(tester.element(button));
      await tester.pump();
      await tester.tap(find.text('交互'));
      await tester.pump(const Duration(milliseconds: 400));
      final loading = find.byKey(const ValueKey('playground-loading'));
      await tester.ensureVisible(loading);
      await tester.pump();
      await tester.tap(loading);
      await tester.pump(const Duration(milliseconds: 200));
      final preview = tester.widget<SfButton>(button);
      expect(preview.loading, isTrue);
      final filled = tester.widget<FilledButton>(
        find.descendant(of: button, matching: find.byType(FilledButton)),
      );
      expect(filled.onPressed, isNull);
      await tester.tap(find.byTooltip('恢复默认'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.widget<SfButton>(button).loading, isFalse);
      expect(find.text('已触发操作'), findsNothing);
    },
  );

  test(
    'following the system preserves an existing request for reduced motion',
    () {
      const system = MediaQueryData(disableAnimations: true);
      expect(
        const ShowcaseEnvironment().resolveMedia(system).disableAnimations,
        isTrue,
      );
      expect(
        const ShowcaseEnvironment(
          reduceMotion: true,
        ).resolveMedia(system).disableAnimations,
        isTrue,
      );
    },
  );

  testWidgets('motion preview follows the session across details and resets', (
    tester,
  ) async {
    await pump(tester);
    await open(tester, 'motion');
    final size = find.byWidgetPredicate(
      (widget) => widget is SfCard && widget.onTap != null,
    );
    final collapsed = tester.getSize(size).height;
    await tester.tap(find.text('展开'));
    await tester.pump();
    await tester.pump(AppMotion.durationStandard ~/ 2);
    final intermediate = tester.getSize(size).height;
    await tester.pumpAndSettle();
    final expanded = tester.getSize(size).height;
    expect(intermediate, inExclusiveRange(collapsed, expanded));

    await tester.tap(find.byTooltip('预览环境'));
    await tester.pumpAndSettle();
    await choose<bool>(tester, 'showcase-reduce-motion', '减少动画');
    Navigator.of(
      tester.element(find.byType(ShowcaseEnvironmentControls)),
    ).pop();
    await tester.pumpAndSettle();
    expect(find.text('减少动画 · 即时反馈'), findsOneWidget);
    await tester.tap(find.text('点击收起'));
    await tester.pump();
    expect(tester.getSize(size).height, collapsed);
    await open(tester, 'motion');
    await tester.tap(find.text('展开'));
    await tester.pump();
    expect(tester.getSize(size).height, expanded);
    expect(
      MediaQuery.disableAnimationsOf(tester.element(find.byType(ShowcasePage))),
      isFalse,
    );
    await tester.tap(find.byTooltip('预览环境'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('恢复默认'));
    await tester.pump();
    Navigator.of(
      tester.element(find.byType(ShowcaseEnvironmentControls)),
    ).pop();
    await tester.pumpAndSettle();
    expect(MediaQuery.disableAnimationsOf(tester.element(size)), isFalse);
    expect(find.text('点击收起'), findsOneWidget);
  });

  testWidgets(
    'preserves preview theme and text scaling in a nested date dialog and restores the app environment',
    (tester) async {
      const appearance = AppAppearanceSettings(
        incomeColor: 0xFF9254DE,
        expenseColor: 0xFF1976D2,
        backgroundSeedColor: 0xFFE7AE47,
      );
      await pump(tester, appearance: appearance);
      await open(tester, 'datePicker');
      await tester.tap(find.byTooltip('预览环境'));
      await tester.pumpAndSettle();
      await choose<bool>(tester, 'showcase-reduce-motion', '减少动画');
      await choose<ThemeMode>(tester, 'showcase-theme-mode', '暗色');
      expect(
        Theme.of(
          tester.element(find.byKey(const ValueKey('showcase-theme-mode'))),
        ).brightness,
        Brightness.dark,
      );
      await choose<String>(tester, 'showcase-primary-color', '绿色');
      await choose<double>(tester, 'showcase-text-scale', '1.5×');
      Navigator.of(
        tester.element(find.byType(ShowcaseEnvironmentControls)),
      ).pop();
      await tester.pumpAndSettle();
      final detailContext = tester.element(find.byType(ShowcaseDetailPage));
      expect(Theme.of(detailContext).brightness, Brightness.dark);
      final dark = SmartFlowTheme.dark(
        appearance: appearance,
      ).extension<FinanceTheme>()!;
      expect(FinanceTheme.of(detailContext).income, dark.income);
      expect(FinanceTheme.of(detailContext).expense, dark.expense);
      expect(
        Theme.of(detailContext).extension<AppAppearanceTheme>()!.gradientColor,
        Color(appearance.backgroundSeedColor),
      );
      expect(
        Theme.of(detailContext).colorScheme.primary,
        SmartFlowTheme.light().extension<AppThemeExtension>()!.success,
      );
      expect(MediaQuery.textScalerOf(detailContext).scale(20), 30);
      await tester.tap(find.text('选择日期'));
      await tester.pumpAndSettle();
      final dialogContext = tester.element(find.byType(SfDialog));
      expect(Theme.of(dialogContext).brightness, Brightness.dark);
      expect(MediaQuery.textScalerOf(dialogContext).scale(20), 30);
      expect(MediaQuery.disableAnimationsOf(dialogContext), isTrue);
      Navigator.of(dialogContext).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('预览环境'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ShowcaseEnvironmentControls),
          matching: find.text('恢复默认'),
        ),
      );
      await tester.pump();
      Navigator.of(
        tester.element(find.byType(ShowcaseEnvironmentControls)),
      ).pop();
      await tester.pumpAndSettle();
      expect(Theme.of(detailContext).brightness, Brightness.light);
      expect(
        FinanceTheme.of(detailContext).income,
        SmartFlowTheme.light(
          appearance: appearance,
        ).extension<FinanceTheme>()!.income,
      );
      expect(MediaQuery.textScalerOf(detailContext).scale(20), 20);
      expect(MediaQuery.disableAnimationsOf(detailContext), isFalse);
      expect(
        Theme.of(tester.element(find.byType(ShowcasePage))).brightness,
        Brightness.light,
      );
    },
  );

  testWidgets(
    'keeps representative component details usable at large text in dark mode',
    (tester) async {
      await pump(
        tester,
        scaler: const TextScaler.linear(2),
        mode: ThemeMode.dark,
      );
      for (final id in [
        'motion',
        'topAppBar',
        'bottomNavigation',
        'tabBar',
        'periodNavigator',
        'switch',
        'checkbox',
        'radio',
        'slider',
        'stepper',
        'chip',
        'choiceChips',
        'formSection',
        'formItem',
        'textField',
        'selectField',
        'searchField',
        'groupedChoiceGrid',
        'surface',
        'card',
        'labels',
        'metric',
        'moneyText',
        'transactionRows',
        'summaryCard',
        'categoryTreeSelect',
        'categoryGridPicker',
        'categoryPicker',
        'installmentSummary',
        'rollingNumber',
        'buttons',
        'iconButton',
        'floatingActionButton',
        'swipeAction',
        'segmentedControl',
        'statusBadge',
        'statusFeedback',
        'listSection',
        'listItem',
        'sectionHeader',
      ]) {
        await open(tester, id);
        if (showcaseExamples.singleWhere((e) => e.id == id).category == '按钮') {
          for (final label in ['外观', '交互']) {
            final tab = find.widgetWithText(Tab, label);
            await tester.ensureVisible(tab);
            await tester.pump();
            await tester.tap(tab);
            await tester.pump(const Duration(milliseconds: 400));
            expect(find.byType(SfSlider), findsNothing, reason: id);
          }
          expect(
            find.widgetWithText(
              SfListItem,
              id == 'segmentedControl' ? '触觉反馈' : '按压缩放',
            ),
            findsOneWidget,
            reason: id,
          );
        }
        expect(tester.takeException(), isNull, reason: id);
      }
    },
  );

  testWidgets(
    'keeps the app return button and gives system back to the component detail first',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SmartFlowTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BusinessIconScope(
                      registry: registry,
                      child: const ShowcasePage(),
                    ),
                  ),
                ),
                child: const Text('打开示例'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开示例'));
      await tester.pumpAndSettle();
      await open(tester, 'surface');
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.byType(ShowcaseDetailPage), findsNothing);
      expect(find.byType(SearchBar), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.byType(ShowcasePage), findsNothing);
      expect(find.text('打开示例'), findsOneWidget);
    },
  );
}
