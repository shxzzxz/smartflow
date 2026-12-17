import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/application/shared/app_appearance_settings.dart';
import 'package:smartflow/design_system/theme/app_appearance_theme.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/feature/shared/theme/finance_theme.dart';
import 'package:smartflow/showcase/showcase_page.dart';
import 'package:smartflow/showcase/catalog/showcase_catalog.dart';
import 'package:smartflow/showcase/page/showcase_detail_page.dart';
import 'package:smartflow/showcase/framework/showcase_environment.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/widget/picker/app_datetime_picker.dart';
import 'package:smartflow/design_system/widget/action/app_submit_button.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/design_system/widget/display/app_label.dart';
import 'package:smartflow/design_system/widget/settings/app_settings_row.dart';
import 'package:smartflow/design_system/widget/selection/app_choice_chip_group.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_row.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BusinessIconRegistry registry;
  setUpAll(() async => registry = await BusinessIconRegistry.load(rootBundle));

  test('registers unique component families in populated categories', () {
    expect(showcaseCategoryGroups, ['设计基础', '基础组件', '业务组件', '功能组合']);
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
    expect(showcaseExamples, isNotEmpty);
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
    await tester.tap(find.text(label).last);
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

  testWidgets(
    'chip parameters update the preview and reset independently of the filter',
    (tester) async {
      await pump(tester, mode: ThemeMode.dark);
      await open(tester, 'choiceChips');
      final preview = find.byKey(const ValueKey('playground-chips'));
      AppChoiceChipGroup<int> chips() => tester.widget(preview);
      await tapVisible(tester, find.text('多色光晕'));
      expect(chips().selected, 2);
      await choose<AppChoiceChipLayout>(
        tester,
        'playground-chip-layout',
        'equalWidth',
      );
      expect(chips().layout, AppChoiceChipLayout.equalWidth);
      await tapVisible(tester, find.text('可用'));
      expect(chips().enabled, isFalse);
      await tapVisible(tester, find.text('医疗险'));
      final filter = find.byType(AppChoiceChipGroup<int?>);
      expect(tester.widget<AppChoiceChipGroup<int?>>(filter).selected, 0);
      await tapVisible(tester, find.text('恢复默认'));
      expect(chips().layout, AppChoiceChipLayout.wrap);
      expect(chips().enabled, isTrue);
      expect(chips().selected, 0);
      expect(tester.widget<AppChoiceChipGroup<int?>>(filter).selected, 0);
      await tapVisible(tester, find.text('全部'));
      expect(tester.widget<AppChoiceChipGroup<int?>>(filter).selected, isNull);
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
    await choose(tester, 'showcase-theme-mode', '暗色');
    await choose(tester, 'showcase-primary-color', '绿色');
    await choose(tester, 'showcase-text-scale', '1.5×');
    Navigator.of(
      tester.element(find.byType(ShowcaseEnvironmentControls)),
    ).pop();
    await tester.pumpAndSettle();
    expect(amount('123456789'), findsOneWidget);
    await tapVisible(tester, find.text('恢复默认'));
    expect(amount('+1280.00 CNY'), findsOneWidget);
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
    final checkbox = find.descendant(of: row, matching: find.byType(Checkbox));
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('查看详情 · 餐饮'), findsOneWidget);
    await tester.drag(row, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('快捷编辑 · 餐饮'), findsOneWidget);
    await tapVisible(tester, find.text('批量选择'));
    await tapVisible(tester, row);
    expect(tester.widget<Checkbox>(checkbox).value, isTrue);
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
      find.descendant(of: fixed, matching: find.byType(Checkbox)).first,
    );
    expect(find.text('批量选择 · 已选 0 笔'), findsOneWidget);
    await tapVisible(tester, find.text('恢复默认'));
    expect(checkbox, findsNothing);
    expect(tester.widget<TransactionRow>(row).presentation.title, '餐饮');
    expect(find.text('批量选择 · 已选 0 笔'), findsOneWidget);
    await tester.tap(find.byTooltip('恢复默认'));
    await tester.pumpAndSettle();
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
      expect(find.byType(AppSubmitButton), findsNothing);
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
      final entry = find.byKey(const ValueKey('showcase-entry-choiceFormRows'));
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

  testWidgets('drives surface variants and restores the selected parameters', (
    tester,
  ) async {
    await pump(tester);
    await open(tester, 'surface');
    await choose<AppSurfaceVariant>(tester, 'playground-variant', 'outlined');
    expect(
      tester
          .widget<AppSurface>(find.byKey(const ValueKey('playground-surface')))
          .variant,
      AppSurfaceVariant.outlined,
    );
    final reset = find.text('恢复默认');
    await tester.ensureVisible(reset);
    await tester.pump();
    await tester.tap(reset);
    await tester.pump();
    expect(
      tester
          .widget<AppSurface>(find.byKey(const ValueKey('playground-surface')))
          .variant,
      AppSurfaceVariant.filled,
    );
  });

  testWidgets('updates the content label variant and restores its defaults', (
    tester,
  ) async {
    await pump(tester);
    await open(tester, 'labels');
    await choose<AppLabelVariant>(tester, 'label-variant', '描边');
    final label = find.byKey(const ValueKey('playground-label'));
    expect(tester.widget<AppLabel>(label).variant, AppLabelVariant.outlined);
    final reset = find.text('恢复默认');
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(tester.widget<AppLabel>(label).variant, AppLabelVariant.subtle);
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
      expect(
        find.byType(AppSettingsSelectRow<AppSurfaceVariant>),
        findsOneWidget,
      );
      final cardElement = tester.element(card);
      final before = tester.widget<AppSurface>(card).borderRadius;
      await tester.drag(slider, const Offset(70, 0));
      await tester.pumpAndSettle();
      final after = tester.widget<AppSurface>(card).borderRadius;
      expect(after, greaterThan(before));
      expect(tester.element(card), same(cardElement));
      expect(find.text('${after.round()} dp'), findsOneWidget);
      expect(
        tester.getTopLeft(card).dy,
        lessThan(tester.getTopLeft(find.text('典型示例')).dy),
      );
      await tester.tap(find.text('恢复默认'));
      await tester.pumpAndSettle();
      expect(tester.widget<AppSurface>(card).borderRadius, before);
    },
  );

  testWidgets(
    'keeps loading and disabled previews from triggering actions and resets fixture state',
    (tester) async {
      await pump(tester);
      await open(tester, 'submitButton');
      final button = find.byKey(const ValueKey('playground-button'));
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
      expect(find.text('已触发 1 次'), findsOneWidget);
      final loading = find.byKey(const ValueKey('playground-loading'));
      await tester.ensureVisible(loading);
      await tester.pump();
      await tester.tap(loading);
      await tester.pump(const Duration(milliseconds: 200));
      final preview = tester.widget<AppSubmitButton>(button);
      expect(preview.loading, isTrue);
      final filled = tester.widget<FilledButton>(
        find.descendant(of: button, matching: find.byType(FilledButton)),
      );
      expect(filled.onPressed, isNull);
      final reset = find.text('恢复默认');
      await tester.ensureVisible(reset);
      await tester.pump();
      await tester.tap(reset);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.widget<AppSubmitButton>(button).loading, isFalse);
      expect(find.text('已触发 0 次'), findsOneWidget);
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
      (widget) => widget is AppSurface && widget.onTap != null,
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
    'preserves preview theme and text scaling in a root-navigator date dialog and restores the app environment',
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
      final dialogContext = tester.element(find.byType(AppDatePickerDialog));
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
        'surface',
        'frostedSurface',
        'sectionCard',
        'labels',
        'metric',
        'moneyText',
        'transactionRows',
        'summaryCard',
        'categoryTreeSelect',
        'categoryGridPicker',
        'categoryPicker',
        'installmentSummary',
        'supportingItems',
        'buttons',
        'submitButton',
        'inlineActionButton',
        'swipeAction',
        'segmentedControl',
        'statusBadge',
        'statusFeedback',
        'listSection',
      ]) {
        await open(tester, id);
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
