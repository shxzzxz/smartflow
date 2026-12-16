import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/showcase/showcase_page.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/showcase/catalog/showcase_catalog.dart';
import 'package:smartflow/showcase/page/showcase_detail_page.dart';
import 'package:smartflow/design_system/widget/picker/app_datetime_picker.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/form/app_form_section.dart';
import 'package:smartflow/design_system/widget/selection/app_grouped_choice_grid.dart';
import 'package:smartflow/design_system/widget/action/app_inline_action_button.dart';
import 'package:smartflow/design_system/widget/layout/app_list_divider.dart';
import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/selection/app_sliding_segmented_control.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import 'package:smartflow/design_system/widget/display/app_supporting_items.dart';
import 'package:smartflow/design_system/widget/action/app_submit_button.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/design_system/widget/display/app_label.dart';
import 'package:smartflow/design_system/widget/display/app_metric.dart';
import 'package:smartflow/design_system/widget/action/app_swipe_action.dart';
import 'package:smartflow/feature/shared/widget/finance/adaptive_money_text.dart';
import 'package:smartflow/feature/shared/widget/finance/cashflow_summary_card.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import 'package:smartflow/feature/shared/widget/icon/icon_catalog_picker.dart';
import 'package:smartflow/feature/shared/widget/icon/icon_choice_grid.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_amount_input.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_progress_badges.dart';
import 'package:smartflow/feature/shared/widget/transaction/empty_transaction_card.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_row.dart';

// Component suites cover states and layout; this suite covers showcase
// navigation, search, preview registration, and example callbacks.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BusinessIconRegistry iconCatalog;
  setUpAll(() async {
    iconCatalog = await BusinessIconRegistry.load(rootBundle);
  });

  Future<void> pumpShowcase(
    WidgetTester tester, {
    Size surfaceSize = const Size(360, 800),
    TextScaler textScaler = TextScaler.noScaling,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: SmartFlowTheme.light(),
        darkTheme: SmartFlowTheme.dark(),
        themeMode: themeMode,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
        home: BusinessIconScope(
          registry: iconCatalog,
          child: const ShowcasePage(),
        ),
      ),
    );
  }

  Future<void> searchAndOpen(WidgetTester tester, String query) async {
    if (find.byType(ShowcaseDetailPage).evaluate().isNotEmpty) {
      Navigator.of(tester.element(find.byType(ShowcaseDetailPage))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
    }
    await tester.enterText(find.byType(SearchBar), query);
    await tester.pump();
    final example = showcaseExamples.firstWhere(
      (example) => example.matches(query),
    );
    final entry = find.byKey(ValueKey('showcase-entry-${example.id}'));
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(entry);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  testWidgets('transaction picker creations are local to the open preview', (
    tester,
  ) async {
    await pumpShowcase(tester);
    await searchAndOpen(tester, 'showTagMultiSelectSheet');
    await tester.tap(find.text('标签'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '装修');
    await tester.pump();
    await tester.tap(find.text('创建标签“装修”'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.text('装修'), findsOneWidget);

    await tester.tap(find.text('对手方'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '家具店');
    await tester.pump();
    await tester.tap(find.text('创建对手方“家具店”'));
    await tester.pumpAndSettle();
    expect(find.text('家具店'), findsOneWidget);

    await searchAndOpen(tester, 'showCounterpartySingleSelectSheet');
    await tester.tap(find.text('标签'));
    await tester.pumpAndSettle();
    expect(find.text('旅行'), findsOneWidget);
    expect(find.text('装修'), findsNothing);
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('对手方'));
    await tester.pumpAndSettle();
    expect(find.text('社区超市'), findsOneWidget);
    expect(find.text('家具店'), findsNothing);
  });

  testWidgets('supports dark mode and large text across component categories', (
    tester,
  ) async {
    await pumpShowcase(
      tester,
      surfaceSize: const Size(360, 800),
      textScaler: const TextScaler.linear(2),
      themeMode: ThemeMode.dark,
    );

    for (final category in showcaseCategoryEntries) {
      final entry = find.byKey(ValueKey('showcase-category-${category.id}'));
      await tester.scrollUntilVisible(
        entry,
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.text(category.title), findsOneWidget, reason: category.id);
      if (category.id == 'actions') {
        expect(
          find.text('FilledButton / OutlinedButton / TextButton / IconButton'),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull, reason: category.id);
      await tester.tap(find.byTooltip('返回').first);
      await tester.pumpAndSettle();
    }

    expect(
      Theme.of(tester.element(find.byType(ShowcasePage))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('browses categories before opening their component list', (
    tester,
  ) async {
    await pumpShowcase(tester);

    expect(find.text('组件'), findsOneWidget);
    expect(find.text('搜索组件'), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    expect(find.byKey(const ValueKey('showcase-entry-surface')), findsNothing);

    final financeCategory = find.byKey(
      const ValueKey('showcase-category-finance'),
    );
    await tester.scrollUntilVisible(
      financeCategory,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(financeCategory);
    await tester.pumpAndSettle();

    expect(find.text('金额文本'), findsOneWidget);
    expect(find.text('色彩语义'), findsNothing);
    expect(find.text('搜索金额与财务信息'), findsOneWidget);

    await tester.enterText(find.byType(SearchBar), 'activityRows');
    await tester.pump();
    expect(find.text('动态记录'), findsOneWidget);
    expect(find.text('金额文本'), findsNothing);

    await tester.enterText(find.byType(SearchBar), 'AppSurface');
    await tester.pump();
    expect(find.text('未找到匹配组件'), findsOneWidget);

    await tester.tap(find.byTooltip('返回').first);
    await tester.pumpAndSettle();
    expect(find.text('搜索组件'), findsOneWidget);
    expect(
      tester.widget<SearchBar>(find.byType(SearchBar)).controller!.text,
      '',
    );
  });

  testWidgets('finds component families and replaces the previous search', (
    tester,
  ) async {
    await pumpShowcase(tester);

    const examples = <String, (String, Type?, Type?)>{
      '  CoLoRSeMaNtIcS  ': ('色彩语义', null, null),
      'AppSummaryCard': ('概览卡片', null, null),
      'FinanceActivityRow': ('动态记录', null, null),
      'InsuranceCoverageOverviewCard': ('保障责任卡片', null, null),
      'AppTextFormField': ('表单字段', null, null),
      'AppPlainFormRow': ('基础表单行', null, null),
      'AppSelectMenu': ('选择菜单', null, null),
      'CategoryProgressListItem': ('分类进度项', null, null),
      'TreeSelect': ('树形选择', null, null),
      'TransactionFeedScrollView': ('交易 Feed', null, null),
      'AppSpacing': ('间距', null, null),
      'AppRadius': ('圆角', null, null),
      'TransactionRow': ('交易行', TransactionRow, EmptyTransactionCard),
      '快捷编辑': ('交易行', TransactionRow, null),
      '币种精度': ('金额文本', SummaryMoneyText, null),
      'EmptyTransactionCard': ('交易 Feed', EmptyTransactionCard, null),
      'AppEmptyState': ('空状态面板', AppEmptyState, null),
      'AppPlainTextFormRow': ('文本输入行', AppPlainTextFormRow, AppSubmitButton),
      'AppPlainIntegerFormRow': ('文本输入行', AppPlainIntegerFormRow, null),
      'MoneyPlainFormRow': ('金额输入行', MoneyPlainFormRow, null),
      'TransactionAmountInput': ('交易金额面板', TransactionAmountInput, null),
      'BusinessIconBubble': ('图标展示', BusinessIcon, IconChoiceGrid),
      'IconChoiceGrid': ('图标选择网格', IconChoiceGrid, null),
      'IconCatalogPicker': ('图标目录选择', IconCatalogPicker, null),
      'SummaryMoneyText': ('金额文本', SummaryMoneyText, null),
      'ComparedMoneyText': ('金额文本', ComparedMoneyText, null),
      'CashflowSummaryCard': ('现金流汇总卡', CashflowSummaryCard, null),
      'AppSlidingSegmentedControl': (
        '分段控件',
        AppSlidingSegmentedControl<int>,
        null,
      ),
      'AppSurface': ('通用表面', AppSurface, null),
      'AppLabel': ('内容标签', AppLabel, LinearProgressIndicator),
      'AppMetric': ('指标', AppMetric, null),
      'LinearProgressIndicator': ('进度条', LinearProgressIndicator, AppLabel),
      'AppPageHeader': ('页面头部', AppPageHeader, AppFormSection),
      'AppFormSection': ('表单分组', AppFormSection, null),
      'AppListSection': ('分组列表', AppListSection, null),
      'AppStatusBadge': ('状态标签', AppStatusBadge, null),
      'AppSupportingItems': ('辅助信息', AppSupportingItems, null),
      'AppListDivider': ('列表分隔线', AppListDivider, null),
    };

    String? previousTitle;
    for (final entry in examples.entries) {
      await tester.enterText(find.byType(SearchBar), entry.key);
      await tester.pump();

      final (title, componentType, excludedType) = entry.value;
      final example = showcaseExamples.firstWhere(
        (example) => example.title == title,
      );
      final catalogEntry = find.byKey(ValueKey('showcase-entry-${example.id}'));
      await tester.ensureVisible(catalogEntry);
      await tester.pump();
      await tester.tap(catalogEntry);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.text(title), findsOneWidget, reason: entry.key);
      if (componentType != null) {
        expect(find.byType(componentType), findsWidgets, reason: entry.key);
      }
      if (excludedType != null) {
        expect(find.byType(excludedType), findsNothing, reason: entry.key);
      }
      if (previousTitle != null && previousTitle != title) {
        expect(find.text(previousTitle), findsNothing, reason: entry.key);
      }
      expect(tester.takeException(), isNull, reason: entry.key);
      previousTitle = title;
      Navigator.of(tester.element(find.byType(ShowcaseDetailPage))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
    }
  });

  testWidgets('clears a global component search from the search bar', (
    tester,
  ) async {
    await pumpShowcase(tester);

    await tester.enterText(find.byType(SearchBar), 'AppSpacing');
    await tester.pump();

    expect(find.byTooltip('清除搜索'), findsOneWidget);
    expect(find.text('间距'), findsOneWidget);
    expect(find.text('色彩语义'), findsNothing);

    await tester.tap(find.byTooltip('清除搜索'));
    await tester.pump();

    expect(find.byTooltip('清除搜索'), findsNothing);
    expect(
      find.byKey(const ValueKey('showcase-category-display')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('showcase-entry-colorSemantics')),
      findsNothing,
    );
  });

  testWidgets('separates generic tree selection from category customization', (
    tester,
  ) async {
    await pumpShowcase(tester);
    await searchAndOpen(tester, '树形选择');
    expect(find.text('文档'), findsWidgets);
    expect(find.text('餐饮'), findsNothing);
    await searchAndOpen(tester, '分类树选择');
    expect(find.text('餐饮'), findsOneWidget);
    expect(find.text('文档'), findsNothing);
    await tester.tap(find.text('午餐'));
    await tester.pump();
    expect(
      tester
          .widget<ListTile>(
            find.ancestor(of: find.text('午餐'), matching: find.byType(ListTile)),
          )
          .selected,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('previews confirmation dialogs and returns their result', (
    tester,
  ) async {
    await pumpShowcase(tester);
    await searchAndOpen(tester, '确认对话框');
    await tester.tap(find.text('打开示例'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    expect(find.text('结果：已确认'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opens the cascade multi-select example', (tester) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'AppCascadeMultiSelect');
    expect(find.text('级联多选'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, '打开'));
    await tester.pumpAndSettle();

    expect(find.text('选择项目'), findsOneWidget);
    expect(find.text('父级项目'), findsOneWidget);
    expect(find.text('子级项目'), findsNothing);

    await tester.tap(find.text('父级项目'));
    await tester.pump();
    expect(find.text('子级项目'), findsOneWidget);

    await tester.tap(find.text('子级项目'));
    await tester.pump();
    expect(find.text('孙级项目'), findsOneWidget);
  });

  testWidgets('opens the app date picker from the date examples', (
    tester,
  ) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'AppDatePicker');
    expect(find.text('日期选择器'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '选择日期'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '选择时间'), findsNothing);
    expect(find.text('色彩语义'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, '选择日期'));
    await tester.pumpAndSettle();

    expect(find.byType(AppDatePickerDialog), findsOneWidget);
  });

  testWidgets('selects a sample account through the account picker sheet', (
    tester,
  ) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'AccountPlainFormRow');

    expect(find.text('业务字段行'), findsOneWidget);
    expect(find.text('现金账户'), findsOneWidget);

    await tester.tap(find.text('现金账户'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('account-picker-layout-toggle')),
      findsOneWidget,
    );
    expect(find.text('选择账户'), findsNothing);
    expect(find.text('工资卡'), findsOneWidget);

    await tester.tap(find.text('工资卡'));
    await tester.pumpAndSettle();

    expect(find.text('选择账户'), findsNothing);
    expect(find.text('工资卡'), findsOneWidget);
    expect(find.text('现金账户'), findsNothing);
  });

  testWidgets('shows grouped choice grids and reports selection', (
    tester,
  ) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'AppGroupedChoiceGrid');

    expect(find.text('分组选择网格'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-choice-grid-expense')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('app-choice-grid-income')),
      findsOneWidget,
    );

    await tester.tap(find.text('AA'));
    await tester.pumpAndSettle();

    final grid = tester.widget<AppGroupedChoiceGrid<String>>(
      find.byType(AppGroupedChoiceGrid<String>),
    );
    expect(grid.selectedId, 'expense-aa');
  });

  testWidgets('switches category roots in the category grid picker', (
    tester,
  ) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'CategoryGridPicker');

    expect(find.text('分类网格选择'), findsOneWidget);
    expect(find.text('早餐'), findsOneWidget);
    expect(find.text('午餐'), findsOneWidget);

    await tester.tap(find.text('交通'));
    await tester.pumpAndSettle();

    expect(find.text('早餐'), findsNothing);
    expect(find.text('午餐'), findsNothing);
  });

  testWidgets('shows the category picker and switches root navigation', (
    tester,
  ) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'CategoryPickerSheet');

    expect(find.text('分类分级单选'), findsOneWidget);
    expect(find.text('午餐'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('category-picker-root-cat-salary')),
    );
    await tester.pumpAndSettle();

    expect(find.text('基本工资'), findsOneWidget);
  });

  testWidgets('aggregates transaction badges when width is constrained', (
    tester,
  ) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'TransactionProgressBadges');

    expect(find.text('交易进度徽章'), findsOneWidget);
    expect(find.byType(TransactionProgressBadges), findsNWidgets(2));
    expect(find.textContaining('+'), findsWidgets);
  });

  testWidgets('shows the transaction day card with daily totals', (
    tester,
  ) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'TransactionDayCard');

    expect(find.text('交易日卡片'), findsOneWidget);
    expect(find.text('5月20日'), findsOneWidget);
    expect(find.text('8000'), findsOneWidget);
    expect(find.text('68'), findsOneWidget);
    expect(find.byType(TransactionRow), findsNWidgets(6));
    expect(find.byType(EmptyTransactionCard), findsNothing);

    await tester.tap(find.text('餐饮'));
    await tester.pump();

    expect(find.text('打开交易详情'), findsOneWidget);
  });

  testWidgets(
    'shows the inline action button as a separate component example',
    (tester) async {
      await pumpShowcase(tester);

      await searchAndOpen(tester, 'AppInlineActionButton');

      expect(find.text('行内操作按钮'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('showcase-fixed-inlineActionButton')),
          matching: find.byType(AppInlineActionButton),
        ),
        findsNWidgets(2),
      );

      await tester.tap(find.text('刷新'));
      await tester.pump();

      expect(find.text('行内操作已触发'), findsOneWidget);
    },
  );

  testWidgets('shows settings rows with a full-row select trigger', (
    tester,
  ) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'AppSettingsSelectRow');

    expect(find.text('设置行'), findsOneWidget);
    expect(find.text('显示余额'), findsOneWidget);
    expect(find.text('下拉灵敏度'), findsOneWidget);
    await tester.tap(find.text('下拉灵敏度'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('稳妥'));
    await tester.pumpAndSettle();
    expect(find.text('稳妥'), findsOneWidget);
  });

  testWidgets('shows submit button states with generic labels', (tester) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'AppSubmitButton');

    expect(find.text('提交按钮'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('showcase-fixed-submitButton')),
        matching: find.byType(AppSubmitButton),
      ),
      findsNWidgets(4),
    );
    expect(find.text('默认状态'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('showcase-fixed-submitButton')),
        matching: find.text('危险操作'),
      ),
      findsOneWidget,
    );
    expect(find.text('加载状态'), findsOneWidget);
    expect(find.text('禁用状态'), findsOneWidget);
    expect(find.text('主要按钮'), findsOneWidget);
    expect(find.text('危险按钮'), findsOneWidget);
    expect(find.text('保存'), findsNothing);
    expect(find.text('保存中'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, '主要按钮'));
    await tester.pump();
    expect(find.text('已触发主要按钮'), findsOneWidget);
  });

  testWidgets('keeps swipe actions and message feedback separate', (
    tester,
  ) async {
    await pumpShowcase(tester);

    await searchAndOpen(tester, 'AppSwipeAction');

    expect(find.text('滑动操作'), findsOneWidget);
    final rows = find.byType(AppSwipeAction);
    expect(rows, findsNWidgets(2));
    await tester.drag(
      rows.first,
      Offset(tester.getSize(rows.first).width * .5, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('单操作已触发编辑'), findsOneWidget);
    await tester.ensureVisible(rows.last);
    await tester.drag(
      rows.last,
      Offset(tester.getSize(rows.last).width * .6, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('双操作已触发删除'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '显示成功提示'), findsNothing);

    await searchAndOpen(tester, 'AppStatusBanner');

    expect(find.text('状态提示'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('showcase-fixed-statusFeedback')),
        matching: find.byType(AppStatusBanner),
      ),
      findsNWidgets(4),
    );
    expect(find.text('操作成功的提示文案'), findsOneWidget);
    expect(find.text('操作失败的提示文案'), findsOneWidget);
    expect(find.byType(AppSwipeAction), findsNothing);

    await searchAndOpen(tester, 'SnackBar');

    expect(find.text('消息提示'), findsOneWidget);
    expect(find.byType(AppSwipeAction), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, '显示成功提示'));
    await tester.pump();
    expect(find.text('操作成功'), findsOneWidget);
  });
}
