import 'package:smartflow/core/money/currency.dart';
import '../../../helper/booking_context_fixtures.dart';
import '../../../helper/ledger_configuration_override.dart';
import '../../../helper/book_selection_override.dart';
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/intake/intake_import_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/import/page/import_page.dart';
import 'package:smartflow/feature/import/presentation/import_presentation.dart';
import 'package:smartflow/feature/shared/widget/account/account_picker_sheet.dart';
import 'package:smartflow/feature/shared/widget/category/category_picker_sheet.dart';

void main() {
  testWidgets('upload dropzone picks files and keeps package actions visible', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(_plan()),
        picker: _FakePicker(_bundle()),
      ),
    );
    await tester.pump();

    expect(find.text('点击选择文件'), findsOneWidget);
    expect(find.textContaining('XLS 文件请先另存为'), findsOneWidget);
    expect(find.byTooltip('清空'), findsNothing);
    expect(find.byTooltip('添加文件'), findsNothing);
    expect(find.text('解析文件'), findsNothing);
    expect(find.text('共 1 个文件'), findsNothing);

    await tester.tap(find.text('点击选择文件'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('清空'), findsOneWidget);
    expect(find.byTooltip('添加文件'), findsOneWidget);
    expect(find.text('解析文件'), findsOneWidget);
    expect(find.text('共 1 个文件'), findsOneWidget);
    expect(find.byTooltip('移除文件'), findsNothing);

    await tester.tap(find.byTooltip('添加文件'));
    await tester.pumpAndSettle();

    expect(find.text('共 2 个文件'), findsOneWidget);
  });

  testWidgets('shows import sources and recent history entry points', (
    tester,
  ) async {
    await tester.pumpWidget(_app(page: const ImportPage()));
    await tester.pump();

    expect(find.text('数据导入'), findsOneWidget);
    expect(find.text('一木记账'), findsOneWidget);
    expect(find.text('微信账单'), findsOneWidget);
    expect(find.text('支付宝账单'), findsOneWidget);
    expect(find.text('京东商城账单'), findsOneWidget);
    expect(find.text('先享后付会识别成付款日交易'), findsNothing);
    expect(find.text('云闪付账单'), findsOneWidget);
    expect(find.text('其他格式'), findsOneWidget);
    expect(find.text('查看全部'), findsOneWidget);
  });

  testWidgets('Alipay process page exposes its CSV-only file hint', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(page: const ImportProcessPage(source: ImportEntrySource.alipay)),
    );
    await tester.pump();

    expect(find.text('支付宝账单'), findsOneWidget);
    expect(find.text('支持支付宝导出的交易明细 CSV 文件'), findsOneWidget);
    expect(find.text('先享后付会识别成付款日交易'), findsNothing);
    expect(find.textContaining('XLS 文件请先另存为'), findsNothing);
  });

  testWidgets('WeChat process page exposes its XLSX file hint', (tester) async {
    await tester.pumpWidget(
      _app(page: const ImportProcessPage(source: ImportEntrySource.wechat)),
    );
    await tester.pump();

    expect(find.text('微信账单'), findsOneWidget);
    expect(find.text('支持微信导出的账单 XLSX 文件'), findsOneWidget);
    expect(find.text('先享后付会识别成付款日交易'), findsNothing);
    expect(find.textContaining('XLS 文件请先另存为'), findsNothing);
  });

  testWidgets('JD process page exposes its CSV-only file hint', (tester) async {
    await tester.pumpWidget(
      _app(page: const ImportProcessPage(source: ImportEntrySource.jd)),
    );
    await tester.pump();

    expect(find.text('京东商城账单'), findsOneWidget);
    expect(find.text('支持京东商城导出的交易流水 CSV 文件'), findsOneWidget);
    expect(find.text('先享后付会识别成付款日交易'), findsOneWidget);
    expect(find.textContaining('XLS 文件请先另存为'), findsNothing);
  });

  testWidgets('shows fatal package issues and keeps the workflow retryable', (
    tester,
  ) async {
    final plan = ImportParseResult(
      source: ImportSource.yimu,
      fatalIssues: const [
        ImportIssue(
          code: 'missing_file_role',
          message: '资料包缺少债务文件。',
          severity: ImportIssueSeverity.fatal,
        ),
      ],
    );
    await tester.pumpWidget(
      _app(planService: _FakePlanService(plan), picker: _FakePicker(_bundle())),
    );
    await _selectAndParse(tester);

    expect(find.text('资料包无法继续解析'), findsOneWidget);
    expect(find.text('资料包缺少债务文件。'), findsOneWidget);
    expect(find.text('共 1 个文件'), findsOneWidget);
  });

  testWidgets('shows status for every file in a multi-file package', (
    tester,
  ) async {
    const transferIssue = ImportIssue(
      code: 'file_decode_failed',
      message: '无法读取一木文件 转账.xls，请重新导出。',
      severity: ImportIssueSeverity.fatal,
      fileType: ImportSourceFileType(
        source: ImportSource.yimu,
        key: 'transfer',
        label: '转账',
      ),
    );
    final plan = ImportParseResult(
      source: ImportSource.yimu,
      fileResults: [
        ImportFileParseResult(
          fileIndex: 0,
          fileName: '账单.xls',
          fileType: const ImportSourceFileType(
            source: ImportSource.yimu,
            key: 'bill',
            label: '账单',
          ),
        ),
        ImportFileParseResult(
          fileIndex: 1,
          fileName: '转账.xls',
          fileType: const ImportSourceFileType(
            source: ImportSource.yimu,
            key: 'transfer',
            label: '转账',
          ),
          fatalIssues: const [transferIssue],
        ),
      ],
      fatalIssues: const [transferIssue],
    );
    final bundle = ImportBundle(
      files: [
        ImportFilePayload(name: '账单.xls', bytes: Uint8List.fromList([1, 2])),
        ImportFilePayload(name: '转账.xls', bytes: Uint8List.fromList([3, 4])),
      ],
    );
    await tester.pumpWidget(
      _app(planService: _FakePlanService(plan), picker: _FakePicker(bundle)),
    );

    await _selectAndParse(tester);

    expect(find.text('账单.xls'), findsOneWidget);
    expect(find.text('转账.xls'), findsOneWidget);
    expect(find.text('共 2 个文件'), findsOneWidget);
    expect(find.text('解析成功'), findsOneWidget);
    expect(find.text('解析失败'), findsOneWidget);
  });

  testWidgets('renders analysis cards without inline mapping or preview data', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _plan();
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(_review(plan)),
      ),
    );
    await _selectAndParse(tester);

    expect(find.text('账户与分类映射'), findsOneWidget);
    expect(find.text('现金'), findsNothing);
    expect(find.byType(ExpansionTile), findsNothing);
    expect(find.text('导入预览'), findsOneWidget);
    expect(find.text('映射成功'), findsOneWidget);
    expect(find.text('无法映射'), findsOneWidget);
    expect(find.text('解析成功'), findsWidgets);
    expect(find.text('餐饮'), findsNothing);
    expect(find.text('导入检查与选择'), findsNothing);
    expect(find.text('已过滤来源记录'), findsNothing);
    expect(find.text('导入'), findsOneWidget);
  });

  testWidgets('shows non-fatal parse-unit issues alongside usable results', (
    tester,
  ) async {
    final plan = _plan().copyWith(
      issues: const [
        ImportIssue(
          code: 'parse_unit_companion_file_missing',
          message: '联合解析缺少伴随文件：C。',
          severity: ImportIssueSeverity.blocking,
        ),
      ],
    );
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(_review(plan)),
      ),
    );

    await _selectAndParse(tester);

    expect(find.text('解析步骤需要注意'), findsOneWidget);
    expect(find.text('联合解析缺少伴随文件：C。'), findsOneWidget);
  });

  testWidgets('shows mapping analysis and opens all mappings as a page', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _mappingPlan();
    final workflow = _FakeWorkflow(_mappingReview(plan));
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: workflow,
      ),
    );
    await _selectAndParse(tester);

    expect(find.text('审阅摘要'), findsNothing);
    expect(find.textContaining('应用建议'), findsNothing);
    expect(find.text('新建账户'), findsNothing);
    expect(find.text('新建收入分类'), findsNothing);
    expect(find.text('新建支出分类'), findsNothing);
    for (var index = 1; index <= 6; index++) {
      expect(find.text('来源账户$index'), findsNothing);
    }
    expect(find.text('来源账户6'), findsNothing);
    expect(find.text('保存映射配置'), findsOneWidget);
    expect(find.text('确认配置'), findsNothing);

    await tester.tap(find.text('查看全部').first);
    await tester.pumpAndSettle();

    expect(find.text('账户与分类映射'), findsOneWidget);
    expect(find.text('来源账户6'), findsWidgets);
    expect(find.text('映射概览'), findsOneWidget);
    expect(find.text('保存映射配置'), findsNothing);
    expect(find.widgetWithText(SfButton, '确认'), findsOneWidget);

    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    expect(workflow.reviewCalls, 2);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, '导入'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('splits account and category mappings into separate cards', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _plan();
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(_review(plan)),
      ),
    );
    await _selectAndParse(tester);

    await tester.tap(find.text('查看全部').first);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('import-mapping-account-card')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('import-mapping-category-card')),
      findsOneWidget,
    );
    expect(find.text('未提取到需要映射的来源账户。'), findsNothing);
    expect(find.text('未提取到需要映射的来源分类。'), findsNothing);
    expect(find.text('现金'), findsWidgets);
    expect(find.text('餐饮'), findsWidgets);
  });

  testWidgets(
    'reviews inferred categories without presenting them as reusable source mappings',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(480, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final base = _plan();
      final expense = base.groups.single.topLevel as ImportExpenseDraft;
      const category = ImportCategoryReference.inferred(
        candidateKey: 'candidate:expense:1',
        matchingText: '拿铁',
        kind: ImportCategoryKind.expense,
      );
      final plan = base.copyWith(
        sourceEntities: base.sourceAccounts,
        groups: [
          base.groups.single.copyWith(
            topLevel: ImportExpenseDraft(
              bookingRates: testBookingRates(),
              amount: expense.amount,
              paidFrom: expense.paidFrom,
              category: category,
              occurredAt: expense.occurredAt,
            ),
          ),
        ],
      );
      final original = _review(plan);
      final key = ImportMappingKey.fromCategory(plan.source, category);
      final mappings = {
        for (final entry in original.effectiveMappings.entries)
          if (entry.key.entityKind == ImportEntityKind.account)
            entry.key: entry.value,
        key: 'food',
      };
      final review = ImportPlanReview(
        plan: plan,
        defaultMappings: const {},
        effectiveMappings: mappings,
        suggestions: const [],
        targets: original.targets,
        mappingItems: [
          original.mappingItems.first,
          ImportMappingReviewItem(
            key: key,
            sourceName: '拿铁',
            sourceDescription: '支出分类建议',
            action: ImportMappingAction.map,
            targetId: 'food',
            targetName: '餐饮',
            targetPath: '餐饮',
            targetDescription: '支出分类',
            existingTargetOptions:
                original.mappingItems.last.existingTargetOptions,
            decision: const ExistingTargetDecision('food'),
          ),
        ],
        groups: [
          ImportGroupReview(
            index: 0,
            group: plan.groups.single,
            issues: const [],
            isExactDuplicate: false,
            isSuspectedDuplicate: false,
            effectiveMappings: mappings,
          ),
        ],
      );
      await tester.pumpWidget(
        _app(
          planService: _FakePlanService(plan),
          picker: _FakePicker(_bundle()),
          workflow: _FakeWorkflow(review),
        ),
      );
      await _selectAndParse(tester);
      expect(find.textContaining('分类建议只对本次生效'), findsOneWidget);
      await tester.tap(find.text('查看全部').first);
      await tester.pumpAndSettle();
      expect(find.text('支出分类建议'), findsOneWidget);
      await tester.tap(
        find.byKey(
          const ValueKey('import-mapping-item-category-candidate:expense:1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CategoryPickerSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('import-mapping-create')), findsNothing);
      await tester.tap(
        find.byKey(const ValueKey('category-picker-root-transport')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('category-picker-option-transport')),
      );
      await tester.pumpAndSettle();
      expect(find.text('交通'), findsWidgets);
      await tester.tap(find.text('确认'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看全部').last);
      await tester.pumpAndSettle();
      expect(find.text('交通'), findsWidgets);
    },
  );

  testWidgets('opens account and category targets in their dedicated pickers', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _plan();
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(_review(plan)),
      ),
    );
    await _selectAndParse(tester);
    await tester.tap(find.text('查看全部').first);
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('import-mapping-item-account-account:cash')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AccountPickerOptionsSheet), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('account-picker-account-cash')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(
        const ValueKey('import-mapping-item-category-category:expense:餐饮'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CategoryPickerSheet), findsOneWidget);
    expect(
      find.byKey(const ValueKey('category-picker-option-food')),
      findsOneWidget,
    );
    final pickerSize = tester.getSize(find.byType(CategoryPickerSheet));
    expect(pickerSize.height, lessThanOrEqualTo(440));

    await tester.tap(
      find.byKey(const ValueKey('category-picker-root-transport')),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(CategoryPickerSheet)), pickerSize);
    await tester.tap(
      find.byKey(const ValueKey('category-picker-option-transport')),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('shows creation and restore actions directly in the header', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _mappingPlan();
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(_mappingReview(plan)),
      ),
    );
    await _selectAndParse(tester);
    await tester.tap(find.text('查看全部').first);
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(
        const ValueKey('import-mapping-item-account-account:source-2'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('新建'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('import-mapping-create')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(
        const ValueKey('import-mapping-item-account-account:source-1'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-picker-account-cash')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(
        const ValueKey('import-mapping-item-account-account:source-1'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('默认'), findsOneWidget);
  });

  testWidgets('opens all import previews as a page', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _plan();
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(_review(plan)),
      ),
    );
    await _selectAndParse(tester);
    await _confirmMappingsAndPreparePreview(tester);

    await tester.tap(find.text('查看全部').last);
    await tester.pumpAndSettle();

    expect(find.text('导入预览'), findsOneWidget);
    expect(find.text('解析概览'), findsOneWidget);
    expect(find.text('餐饮'), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(SfTopAppBar),
        matching: find.byType(SfButton),
      ),
      findsNWidgets(2),
    );
    expect(find.text('全不选'), findsOneWidget);
    expect(find.text('确认'), findsOneWidget);
    expect(find.text('清除'), findsNothing);
    expect(find.byType(SfCheckbox), findsOneWidget);
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(find.text('解析概览'), findsNothing);
  });

  testWidgets('shows confirmation details on the third row', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _plan();
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(_warningReview(plan)),
      ),
    );
    await _selectAndParse(tester);
    await _confirmMappingsAndPreparePreview(tester);

    await tester.tap(find.text('查看全部').last);
    await tester.pumpAndSettle();

    expect(find.text('有 1 条交易需要确认后才能导入。'), findsOneWidget);
    expect(find.text('警告'), findsOneWidget);
    expect(find.text('请确认这条交易的来源提示。'), findsOneWidget);
    expect(find.byType(SfCheckbox), findsOneWidget);
    expect(tester.widget<SfCheckbox>(find.byType(SfCheckbox)).value, isFalse);
    expect(find.text('已选 0 笔'), findsOneWidget);

    await tester.tap(find.byType(SfCheckbox));
    await tester.pumpAndSettle();

    expect(find.text('解析结果已准备，可查看全部交易预览。'), findsOneWidget);
    expect(find.text('有 1 条交易需要确认后才能导入。'), findsNothing);
    expect(find.text('已选 1 笔'), findsOneWidget);
    expect(tester.widget<SfCheckbox>(find.byType(SfCheckbox)).value, isTrue);

    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    expect(find.text('解析概览'), findsNothing);
  });

  testWidgets('shows batch selection actions by default', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _plan();
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(_review(plan)),
      ),
    );
    await _selectAndParse(tester);
    await _confirmMappingsAndPreparePreview(tester);

    await tester.tap(find.text('查看全部').last);
    await tester.pumpAndSettle();

    expect(find.byType(SfCheckbox), findsOneWidget);
    expect(tester.widget<SfCheckbox>(find.byType(SfCheckbox)).value, isTrue);
    expect(find.text('全不选'), findsOneWidget);
    expect(find.text('已选 1 笔'), findsOneWidget);
    expect(find.text('排除交易'), findsNothing);
    expect(find.text('完成'), findsNothing);

    await tester.tap(find.byType(SfCheckbox));
    await tester.pumpAndSettle();
    expect(tester.widget<SfCheckbox>(find.byType(SfCheckbox)).value, isFalse);
    expect(find.text('已选 0 笔'), findsOneWidget);
    expect(find.text('全选'), findsOneWidget);

    await tester.tap(find.text('全选'));
    await tester.pumpAndSettle();
    expect(tester.widget<SfCheckbox>(find.byType(SfCheckbox)).value, isTrue);
    expect(find.text('已选 1 笔'), findsOneWidget);
    expect(find.text('全不选'), findsOneWidget);

    await tester.tap(find.text('全不选'));
    await tester.pumpAndSettle();
    expect(tester.widget<SfCheckbox>(find.byType(SfCheckbox)).value, isFalse);
    expect(find.text('已选 0 笔'), findsOneWidget);
  });

  testWidgets('keeps already imported rows unselected with a badge', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _plan();
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(_exactDuplicateReview(plan)),
      ),
    );
    await _selectAndParse(tester);
    await _confirmMappingsAndPreparePreview(tester);

    await tester.tap(find.text('查看全部').last);
    await tester.pumpAndSettle();

    expect(find.text('精确重复'), findsOneWidget);
    expect(find.text('该来源交易已导入，原交易仍存在。'), findsOneWidget);
    expect(find.byType(SfCheckbox), findsOneWidget);
    final checkbox = tester.widget<SfCheckbox>(find.byType(SfCheckbox));
    expect(checkbox.value, isFalse);
    expect(checkbox.onChanged, isNotNull);
    expect(find.text('已选 0 笔'), findsOneWidget);
    expect(find.text('全选'), findsOneWidget);

    await tester.tap(find.byType(SfCheckbox));
    await tester.pumpAndSettle();
    expect(tester.widget<SfCheckbox>(find.byType(SfCheckbox)).value, isTrue);
    expect(find.text('已选 1 笔'), findsOneWidget);
  });

  testWidgets('shows parsing problems and skipped reasons on the issues page', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _plan().copyWith(
      filteredRecords: const [
        ImportFilteredRecord(
          reasonCode: 'empty_row',
          reason: '空白记录',
          fileType: ImportSourceFileType(
            source: ImportSource.yimu,
            key: 'bill',
            label: '账单',
          ),
          rowNumber: 8,
        ),
      ],
    );
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(_blockedReview(plan)),
      ),
    );
    await _selectAndParse(tester);
    await _confirmMappingsAndPreparePreview(tester);

    expect(find.text('解析详情'), findsNothing);
    await tester.tap(find.text('查看全部').last);
    await tester.pumpAndSettle();

    expect(find.text('解析详情'), findsOneWidget);
    expect(find.text('无法解析 1 · 已跳过 1'), findsOneWidget);
    expect(find.text('阻断'), findsOneWidget);
    expect(find.text('来源账户缺失，无法生成交易。'), findsOneWidget);
    final blockedCheckbox = tester.widget<SfCheckbox>(find.byType(SfCheckbox));
    expect(blockedCheckbox.value, isFalse);
    expect(blockedCheckbox.onChanged, isNull);

    await tester.tap(find.text('解析详情'));
    await tester.pumpAndSettle();

    expect(find.text('无法解析 (1)'), findsOneWidget);
    expect(find.textContaining('来源账户缺失，无法生成交易。'), findsOneWidget);
    expect(find.text('已跳过记录 (1)'), findsOneWidget);
    expect(find.text('账单文件 · 第 8 行'), findsOneWidget);
    expect(find.text('空白记录'), findsOneWidget);

    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(find.text('阻断'), findsOneWidget);
    expect(find.text('来源账户缺失，无法生成交易。'), findsOneWidget);
  });

  testWidgets('collapses missing accounts into a single no-account mapping', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final base = _plan();
    const missing1 = ImportSourceEntity(
      source: ImportSource.yimu,
      kind: ImportEntityKind.account,
      sourceEntityKey: 'review:missing:account:bill:2:account',
      displayName: '缺失账户（账单文件第 2 行）',
      isReviewPlaceholder: true,
    );
    const missing2 = ImportSourceEntity(
      source: ImportSource.yimu,
      kind: ImportEntityKind.account,
      sourceEntityKey: 'review:missing:account:transfer:3:from',
      displayName: '缺失转出账户（转账文件第 3 行）',
      isReviewPlaceholder: true,
    );
    const missingCategory = ImportSourceEntity(
      source: ImportSource.yimu,
      kind: ImportEntityKind.category,
      sourceEntityKey: 'review:missing:category:income:2',
      displayName: '缺失收入分类（账单文件第 2 行）',
      categoryKind: ImportCategoryKind.income,
      isReviewPlaceholder: true,
    );
    const missingReceivable = ImportSourceEntity(
      source: ImportSource.yimu,
      kind: ImportEntityKind.account,
      sourceEntityKey: 'review:missing:account:advance:4:receivable',
      displayName: '缺失报销应收账户（报销文件第 4 行）',
      isReviewPlaceholder: true,
    );
    final plan = base.copyWith(
      sourceEntities: const [
        missing1,
        missing2,
        missingCategory,
        missingReceivable,
      ],
    );
    final categoryKey = ImportMappingKey.fromEntity(missingCategory);
    final review = ImportPlanReview(
      plan: plan,
      defaultMappings: const {},
      effectiveMappings: {
        ImportMappingKey.fromEntity(missing1): 'ghost',
        ImportMappingKey.fromEntity(missing2): 'ghost',
      },
      suggestions: const [],
      plannedCreations: {
        categoryKey: const ImportMappingCreation(
          name: '缺失收入分类（账单文件第 2 行）',
          descriptor: ImportTargetDescriptor.incomeCategory,
          currency: Currency.cny,
        ),
      },
      targets: const [
        ImportMappingTarget(
          id: 'ghost',
          name: '幽灵账户',
          displayPath: '幽灵账户',
          descriptor: ImportTargetDescriptor.ghostAccount,
          isArchived: false,
        ),
      ],
      mappingItems: [
        ImportMappingReviewItem(
          key: ImportMappingKey.fromEntity(missing1),
          sourceName: '缺失账户',
          sourceDescription: '账户',
          action: ImportMappingAction.map,
          targetName: '无账户',
          targetId: 'ghost',
          targetPath: '无账户',
          targetDescription: '无账户',
          decision: const ExistingTargetDecision('ghost'),
        ),
        ImportMappingReviewItem(
          key: ImportMappingKey.fromEntity(missingCategory),
          sourceName: missingCategory.displayName,
          sourceDescription: '收入分类',
          action: ImportMappingAction.create,
          targetName: missingCategory.displayName,
          targetPath: missingCategory.displayName,
          targetDescription: '收入分类',
          creationOptions: [
            const ImportMappingCreation(
              name: '缺失收入分类（账单文件第 2 行）',
              descriptor: ImportTargetDescriptor.incomeCategory,
              currency: Currency.cny,
            ),
          ],
          decision: const PlannedCreationDecision(
            ImportMappingCreation(
              name: '缺失收入分类（账单文件第 2 行）',
              descriptor: ImportTargetDescriptor.incomeCategory,
              currency: Currency.cny,
            ),
          ),
        ),
        ImportMappingReviewItem(
          key: ImportMappingKey.fromEntity(missingReceivable),
          sourceName: missingReceivable.displayName,
          sourceDescription: '账户',
          action: ImportMappingAction.unresolved,
          targetName: '待配置',
          decision: const UnresolvedDecision('当前映射尚未完成。'),
        ),
      ],
      groups: [
        ImportGroupReview(
          index: 0,
          group: plan.groups.single,
          issues: const [],
          isExactDuplicate: false,
          isSuspectedDuplicate: false,
        ),
      ],
    );
    await tester.pumpWidget(
      _app(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: _FakeWorkflow(review),
      ),
    );
    await _selectAndParse(tester);

    expect(find.text('缺失账户'), findsNothing);
    expect(find.text('无账户'), findsNothing);
    expect(find.text(missing1.displayName), findsNothing);
    expect(find.text(missing2.displayName), findsNothing);
    expect(find.text('幽灵账户'), findsNothing);
    await tester.tap(find.text('查看全部').first);
    await tester.pumpAndSettle();

    expect(find.text('缺失账户'), findsOneWidget);
    expect(find.text('无账户'), findsOneWidget);
    expect(find.text('缺失收入分类（账单文件第 2 行）'), findsWidgets);
    final semanticLabels = tester
        .widgetList<Semantics>(find.byType(Semantics))
        .map((widget) => widget.properties.label)
        .whereType<String>();
    expect(
      semanticLabels,
      contains('缺失收入分类（账单文件第 2 行），导入时新建 缺失收入分类（账单文件第 2 行）'),
    );
    expect(find.text(missingReceivable.displayName), findsWidgets);
    expect(semanticLabels, contains('缺失报销应收账户（报销文件第 4 行），映射到 待配置'));
  });

  testWidgets('history page shows task records and revert action', (
    tester,
  ) async {
    final batch = ImportBatch(
      id: 'batch-1',
      source: ImportSource.yimu,
      status: ImportBatchStatus.imported,
      importedGroupCount: 2,
      createdTransactionCount: 3,
      skippedGroupCount: 1,
      importedAt: DateTime(2026, 7, 22, 10),
    );
    await tester.pumpWidget(
      _app(
        page: const ImportHistoryPage(),
        workflow: _FakeWorkflow(_review(_plan()), batches: [batch]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('一木记账_20260722100000'), findsOneWidget);
    expect(find.text('导入 3 条交易 · 2 个交易组'), findsOneWidget);
    expect(find.text('部分导入'), findsOneWidget);
    expect(find.text('跳过 1 个交易组'), findsOneWidget);
    expect(find.text('撤销批次'), findsOneWidget);
  });

  testWidgets('successful import shows a snackbar and returns to data import', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = _plan();
    final workflow = _FakeWorkflow(
      _review(plan),
      commitResult: ImportCommitResult(
        batch: ImportBatch(
          id: 'batch-success',
          source: ImportSource.yimu,
          status: ImportBatchStatus.imported,
          importedGroupCount: 1,
          createdTransactionCount: 1,
          skippedGroupCount: 0,
          importedAt: DateTime(2026, 7, 22),
        ),
        skippedGroupCount: 0,
      ),
    );
    await tester.pumpWidget(
      _pushedApp(
        planService: _FakePlanService(plan),
        picker: _FakePicker(_bundle()),
        workflow: workflow,
      ),
    );

    await tester.tap(find.text('打开数据导入入口'));
    await tester.pumpAndSettle();
    await _selectAndParse(tester);

    await tester.tap(find.text('查看全部').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, '导入'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('开始导入'));
    await tester.pumpAndSettle();

    expect(find.text('打开数据导入入口'), findsOneWidget);
    expect(find.textContaining('导入成功：1 个交易组'), findsOneWidget);
    expect(workflow.reviewCalls, 2);
  });
}

Widget _app({
  Widget page = const ImportProcessPage(source: ImportEntrySource.yimu),
  ImportPlanAppService? planService,
  ImportWorkflowAppService? workflow,
  ImportFilePicker? picker,
}) {
  return ProviderScope(
    overrides: [
      testLedgerConfigurationOverride(),
      bookSelectionTestOverride,
      bookListTestOverride,
      importPlanAppServiceProvider.overrideWithValue(
        planService ?? _FakePlanService(_plan()),
      ),
      importWorkflowAppServiceProvider.overrideWithValue(
        workflow ?? _FakeWorkflow(_review(_plan())),
      ),
      importFilePickerProvider.overrideWithValue(picker ?? _FakePicker(null)),
    ],
    child: MaterialApp(theme: SmartFlowTheme.light(), home: page),
  );
}

Widget _pushedApp({
  required ImportPlanAppService planService,
  required ImportWorkflowAppService workflow,
  required ImportFilePicker picker,
}) {
  return ProviderScope(
    overrides: [
      testLedgerConfigurationOverride(),
      bookSelectionTestOverride,
      bookListTestOverride,
      importPlanAppServiceProvider.overrideWithValue(planService),
      importWorkflowAppServiceProvider.overrideWithValue(workflow),
      importFilePickerProvider.overrideWithValue(picker),
    ],
    child: MaterialApp(
      theme: SmartFlowTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const ImportProcessPage(source: ImportEntrySource.yimu),
                ),
              ),
              child: const Text('打开数据导入入口'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _selectAndParse(WidgetTester tester) async {
  await tester.pump();
  await tester.tap(find.text('点击选择文件'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('解析文件'));
  await tester.pumpAndSettle();
}

Future<void> _confirmMappingsAndPreparePreview(WidgetTester tester) async {
  await tester.tap(find.text('查看全部').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('确认'));
  await tester.pumpAndSettle();
}

ImportParseResult _mappingPlan() {
  final base = _plan();
  return base.copyWith(
    sourceEntities: [
      for (var index = 1; index <= 6; index++)
        ImportSourceEntity(
          source: ImportSource.yimu,
          kind: ImportEntityKind.account,
          sourceEntityKey: 'account:source-$index',
          displayName: '来源账户$index',
        ),
    ],
  );
}

ImportPlanReview _mappingReview(ImportParseResult plan) {
  const firstKey = ImportMappingKey(
    source: ImportSource.yimu,
    entityKind: ImportEntityKind.account,
    sourceEntityKey: 'account:source-1',
  );
  return ImportPlanReview(
    plan: plan,
    defaultMappings: {firstKey: 'cash'},
    effectiveMappings: {firstKey: 'cash'},
    suggestions: const [],
    plannedCreations: {
      for (var index = 2; index <= 6; index++)
        ImportMappingKey(
          source: ImportSource.yimu,
          entityKind: ImportEntityKind.account,
          sourceEntityKey: 'account:source-$index',
        ): ImportMappingCreation(
          name: '来源账户$index',
          descriptor: ImportTargetDescriptor.fundAccount,
          currency: Currency.cny,
        ),
    },
    targets: const [
      ImportMappingTarget(
        id: 'cash',
        name: '现金',
        displayPath: '现金',
        descriptor: ImportTargetDescriptor.fundAccount,
        isArchived: false,
      ),
    ],
    mappingItems: [
      ImportMappingReviewItem(
        key: firstKey,
        sourceName: '来源账户1',
        sourceDescription: '账户',
        action: ImportMappingAction.map,
        targetName: '现金',
        targetId: 'cash',
        targetPath: '现金',
        targetDescription: '资金账户',
        existingTargetOptions: const [
          ImportMappingTarget(
            id: 'cash',
            name: '现金',
            displayPath: '现金',
            descriptor: ImportTargetDescriptor.fundAccount,
            isArchived: false,
          ),
        ],
        decision: const ExistingTargetDecision('cash'),
      ),
      for (var index = 2; index <= 6; index++)
        ImportMappingReviewItem(
          key: ImportMappingKey(
            source: ImportSource.yimu,
            entityKind: ImportEntityKind.account,
            sourceEntityKey: 'account:source-$index',
          ),
          sourceName: '来源账户$index',
          sourceDescription: '账户',
          action: ImportMappingAction.create,
          targetName: '来源账户$index',
          targetPath: '来源账户$index',
          targetDescription: '资金账户',
          creationOptions: [
            ImportMappingCreation(
              name: '来源账户$index',
              descriptor: ImportTargetDescriptor.fundAccount,
              currency: Currency.cny,
            ),
          ],
          decision: PlannedCreationDecision(
            ImportMappingCreation(
              name: '来源账户$index',
              descriptor: ImportTargetDescriptor.fundAccount,
              currency: Currency.cny,
            ),
          ),
        ),
    ],
    groups: [
      ImportGroupReview(
        index: 0,
        group: plan.groups.single,
        issues: const [],
        isExactDuplicate: false,
        isSuspectedDuplicate: false,
      ),
    ],
  );
}

ImportBundle _bundle() {
  return ImportBundle(
    files: [
      ImportFilePayload(name: '账单.xls', bytes: Uint8List.fromList([1])),
    ],
  );
}

ImportParseResult _plan() {
  return ImportParseResult(
    source: ImportSource.yimu,
    fileResults: [
      ImportFileParseResult(
        fileIndex: 0,
        fileName: '账单.xls',
        fileType: const ImportSourceFileType(
          source: ImportSource.yimu,
          key: 'bill',
          label: '账单',
        ),
      ),
    ],
    sourceEntities: const [
      ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:cash',
        displayName: '现金',
      ),
      ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.category,
        sourceEntityKey: 'category:expense:餐饮',
        displayName: '餐饮',
        categoryKind: ImportCategoryKind.expense,
      ),
    ],
    groups: [
      ImportTransactionGroupDraft(
        topLevel: ImportExpenseDraft(
          bookingRates: testBookingRates(),
          amount: const Money(minorUnits: 1200, currency: Currency.cny),
          paidFrom: const ImportAccountReference.source(
            sourceEntityKey: 'account:cash',
            displayName: '现金',
          ),
          category: const ImportCategoryReference(
            sourceEntityKey: 'category:expense:餐饮',
            path: '餐饮',
            kind: ImportCategoryKind.expense,
          ),
          occurredAt: DateTime(2026, 7, 22),
        ),
        sourceOperationKey: 'operation-1',
        sourceOperationFingerprint: 'fingerprint-1',
        fingerprintVersion: 1,
      ),
    ],
  );
}

ImportPlanReview _review(ImportParseResult plan) {
  return ImportPlanReview(
    plan: plan,
    defaultMappings: const {},
    effectiveMappings: {
      ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.account,
        sourceEntityKey: 'account:cash',
      ): 'cash',
      ImportMappingKey(
        source: ImportSource.yimu,
        entityKind: ImportEntityKind.category,
        sourceEntityKey: 'category:expense:餐饮',
      ): 'food',
    },
    suggestions: const [],
    targets: const [
      ImportMappingTarget(
        id: 'cash',
        name: '现金',
        displayPath: '现金',
        descriptor: ImportTargetDescriptor.fundAccount,
        isArchived: false,
      ),
      ImportMappingTarget(
        id: 'food',
        name: '餐饮',
        displayPath: '餐饮',
        descriptor: ImportTargetDescriptor.expenseCategory,
        isArchived: false,
      ),
      ImportMappingTarget(
        id: 'lunch',
        name: '午餐',
        displayPath: '餐饮 / 午餐',
        descriptor: ImportTargetDescriptor.expenseCategory,
        isArchived: false,
        parentId: 'food',
      ),
      ImportMappingTarget(
        id: 'transport',
        name: '交通',
        displayPath: '交通',
        descriptor: ImportTargetDescriptor.expenseCategory,
        isArchived: false,
      ),
    ],
    mappingItems: [
      ImportMappingReviewItem(
        key: const ImportMappingKey(
          source: ImportSource.yimu,
          entityKind: ImportEntityKind.account,
          sourceEntityKey: 'account:cash',
        ),
        sourceName: '现金',
        sourceDescription: '账户',
        action: ImportMappingAction.map,
        targetName: '现金',
        targetId: 'cash',
        targetPath: '现金',
        targetDescription: '资金账户',
        existingTargetOptions: const [
          ImportMappingTarget(
            id: 'cash',
            name: '现金',
            displayPath: '现金',
            descriptor: ImportTargetDescriptor.fundAccount,
            isArchived: false,
          ),
        ],
        decision: const ExistingTargetDecision('cash'),
      ),
      ImportMappingReviewItem(
        key: const ImportMappingKey(
          source: ImportSource.yimu,
          entityKind: ImportEntityKind.category,
          sourceEntityKey: 'category:expense:餐饮',
        ),
        sourceName: '餐饮',
        sourceDescription: '支出分类',
        action: ImportMappingAction.map,
        targetName: '餐饮',
        targetId: 'food',
        targetPath: '餐饮',
        targetDescription: '支出分类',
        existingTargetOptions: const [
          ImportMappingTarget(
            id: 'food',
            name: '餐饮',
            displayPath: '餐饮',
            descriptor: ImportTargetDescriptor.expenseCategory,
            isArchived: false,
          ),
          ImportMappingTarget(
            id: 'lunch',
            name: '午餐',
            displayPath: '餐饮 / 午餐',
            descriptor: ImportTargetDescriptor.expenseCategory,
            isArchived: false,
            parentId: 'food',
          ),
          ImportMappingTarget(
            id: 'transport',
            name: '交通',
            displayPath: '交通',
            descriptor: ImportTargetDescriptor.expenseCategory,
            isArchived: false,
          ),
        ],
        decision: const ExistingTargetDecision('food'),
      ),
    ],
    groups: [
      ImportGroupReview(
        index: 0,
        group: plan.groups.single,
        issues: const [],
        isExactDuplicate: false,
        isSuspectedDuplicate: false,
      ),
    ],
  );
}

ImportPlanReview _warningReview(ImportParseResult plan) {
  final base = _review(plan);
  return ImportPlanReview(
    plan: plan,
    defaultMappings: base.defaultMappings,
    effectiveMappings: base.effectiveMappings,
    suggestions: base.suggestions,
    targets: base.targets,
    mappingItems: base.mappingItems,
    groups: [
      ImportGroupReview(
        index: 0,
        group: plan.groups.single,
        issues: const [
          ImportIssue(
            code: 'warning',
            message: '请确认这条交易的来源提示。',
            severity: ImportIssueSeverity.warning,
          ),
        ],
        isExactDuplicate: false,
        isSuspectedDuplicate: false,
      ),
    ],
  );
}

ImportPlanReview _exactDuplicateReview(ImportParseResult plan) {
  final base = _review(plan);
  return ImportPlanReview(
    plan: plan,
    defaultMappings: base.defaultMappings,
    effectiveMappings: base.effectiveMappings,
    suggestions: base.suggestions,
    targets: base.targets,
    mappingItems: base.mappingItems,
    groups: [
      ImportGroupReview(
        index: 0,
        group: plan.groups.single,
        issues: const [],
        isExactDuplicate: true,
        isSuspectedDuplicate: false,
      ),
    ],
  );
}

ImportPlanReview _blockedReview(ImportParseResult plan) {
  final base = _review(plan);
  return ImportPlanReview(
    plan: plan,
    defaultMappings: base.defaultMappings,
    effectiveMappings: base.effectiveMappings,
    suggestions: base.suggestions,
    targets: base.targets,
    mappingItems: base.mappingItems,
    groups: [
      ImportGroupReview(
        index: 0,
        group: plan.groups.single,
        issues: const [
          ImportIssue(
            code: 'missing_account',
            message: '来源账户缺失，无法生成交易。',
            severity: ImportIssueSeverity.blocking,
            fileType: ImportSourceFileType(
              source: ImportSource.yimu,
              key: 'bill',
              label: '账单',
            ),
            rowNumber: 3,
          ),
        ],
        isExactDuplicate: false,
        isSuspectedDuplicate: false,
      ),
    ],
  );
}

class _FakePicker implements ImportFilePicker {
  const _FakePicker(this.bundle);

  final ImportBundle? bundle;

  @override
  Future<ImportBundle?> pickBundle({required ImportSource source}) async =>
      bundle;
}

class _FakePlanService implements ImportPlanAppService {
  const _FakePlanService(this.plan);

  final ImportParseResult plan;

  @override
  Future<ImportParseResult> parse({
    required ImportSource source,
    required ImportBundle bundle,
  }) async => plan;

  @override
  ImportParseResult editDraft({
    required ImportParseResult plan,
    required int groupIndex,
    required ImportDraftEdit edit,
    int? childIndex,
  }) => throw UnimplementedError();
}

class _FakeWorkflow implements ImportWorkflowAppService {
  _FakeWorkflow(this.planReview, {this.batches = const [], this.commitResult});

  final ImportPlanReview planReview;
  final List<ImportBatch> batches;
  final ImportCommitResult? commitResult;
  int reviewCalls = 0;

  @override
  Future<ImportPlanReview> review(
    ImportParseResult plan, {
    Map<ImportMappingKey, String> temporaryMappings = const {},
    Map<ImportMappingKey, ImportMappingCreation> plannedCreations = const {},
    Map<int, Map<ImportMappingKey, String>> groupMappingOverrides = const {},
  }) async {
    reviewCalls += 1;
    final resolvedCreations = <ImportMappingKey, ImportMappingCreation>{
      ...planReview.plannedCreations,
      ...plannedCreations,
    };
    final effectiveMappings = <ImportMappingKey, String>{
      ...planReview.effectiveMappings,
      ...temporaryMappings,
    }..removeWhere((key, _) => resolvedCreations.containsKey(key));
    return ImportPlanReview(
      plan: plan,
      defaultMappings: planReview.defaultMappings,
      effectiveMappings: effectiveMappings,
      suggestions: planReview.suggestions,
      plannedCreations: resolvedCreations,
      targets: planReview.targets,
      groupMappingOverrides: groupMappingOverrides,
      mappingItems: planReview.mappingItems,
      groups: [
        for (final group in planReview.groups)
          ImportGroupReview(
            index: group.index,
            group: plan.groups[group.index],
            issues: group.issues,
            isExactDuplicate: group.isExactDuplicate,
            isSuspectedDuplicate: group.isSuspectedDuplicate,
            effectiveMappings: effectiveMappings,
          ),
      ],
    );
  }

  @override
  Future<ImportCommitResult> commit(ImportCommitCommand command) async =>
      commitResult ?? ImportCommitResult(batch: null, skippedGroupCount: 1);

  @override
  Future<List<ImportBatch>> listBatches({ImportSource? source}) async =>
      batches;

  @override
  Future<List<ImportBatchItem>> findBatchItems(String batchId) async => [];

  @override
  Future<ImportBatch> revertBatch(String batchId, {DateTime? revertedAt}) {
    throw UnimplementedError();
  }
}
