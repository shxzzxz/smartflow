import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartflow/app/notification_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/profile/page/profile_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const updateChannel = MethodChannel('com.shxzz.smartflow/app_update');

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(updateChannel, (call) async {
          if (call.method == 'getVersionInfo') {
            return <String, Object?>{
              'versionName': '0.5.1-dev.2',
              'buildNumber': 47,
            };
          }
          return null;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(updateChannel, null);
  });

  testWidgets('shows shortcuts and grouped actions with working destinations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const destinations = {
      '截图记账': '/capture',
      '识别规则': '/profile/recognition-rules',
      '分类管理': '/category',
      '标签管理': '/tags',
      '图标管理': '/profile/icons',
      '对手方管理': '/counterparties',
      '贷款计算器': '/profile/loan-calculator',
      '设置': '/profile/settings',
      '保险': '/insurance',
      '分期产品': '/installment-products',
      '参考利率': '/profile/reference-rates',
      '数据导入': '/profile/import',
      '数据清理': '/profile/data-cleanup',
      '数据备份': '/profile/backup',
      '使用手册': '/profile/manual',
      '软件版本': '/profile/software-version',
      '组件示例': '/dev/design-system',
      '日志': '/dev/logs',
    };
    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfilePage(),
        ),
        for (final path in destinations.values)
          GoRoute(
            path: path,
            builder: (context, state) => Scaffold(body: Text('目标页面：$path')),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationMessagesProvider.overrideWith(
            (ref) => Stream.value(const []),
          ),
        ],
        child: MaterialApp.router(
          theme: SmartFlowTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final title in ['常用功能', '交易', '信贷工具', '数据管理', '帮助与关于', '开发工具']) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('保险'), findsOneWidget);
    expect(find.byTooltip('设置'), findsOneWidget);

    final sections = find.byWidgetPredicate(
      (widget) => widget is AppSurface || widget is SfListSection,
    );
    expect(sections, findsNWidgets(6));
    const groups = [
      ['分类管理', '标签管理', '贷款计算器', '保险'],
      ['截图记账', '识别规则', '图标管理', '对手方管理'],
      ['分期产品', '参考利率'],
      ['数据导入', '数据清理', '数据备份'],
      ['使用手册', '软件版本'],
      ['组件示例', '日志'],
    ];
    for (var index = 0; index < groups.length; index++) {
      for (final label in groups[index]) {
        expect(
          find.descendant(of: sections.at(index), matching: find.text(label)),
          findsOneWidget,
        );
      }
    }
    expect(
      find.byKey(const ValueKey('profile-entry-row-图标管理')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('profile-grid-entry-图标管理')), findsNothing);
    expect(find.text('账户管理'), findsNothing);
    expect(find.text('0.5.1-dev.2'), findsOneWidget);
    expect(
      tester.getCenter(find.text('0.5.1-dev.2')).dx,
      greaterThan(tester.getCenter(find.text('软件版本')).dx),
    );
    expect(
      tester.getCenter(find.text('0.5.1-dev.2')).dy,
      tester.getCenter(find.text('软件版本')).dy,
    );
    final versionRow = find.byKey(const ValueKey('profile-entry-row-软件版本'));
    final versionValue = find.byKey(const ValueKey('profile-entry-value-软件版本'));
    final versionArrow = find.descendant(
      of: versionRow,
      matching: find.byIcon(RemixIcons.arrow_right_s_line),
    );
    expect(
      tester.getRect(versionArrow).left - tester.getRect(versionValue).right,
      lessThan(8),
    );
    expect(tester.takeException(), isNull);

    for (final destination in destinations.entries) {
      final listEntry = find.byKey(
        ValueKey('profile-entry-row-${destination.key}'),
      );
      final gridEntry = find.byKey(
        ValueKey('profile-grid-entry-${destination.key}'),
      );
      final entry = destination.key == '设置'
          ? find.byKey(const ValueKey('profile-settings'))
          : listEntry.evaluate().isNotEmpty
          ? listEntry
          : gridEntry;
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.text('目标页面：${destination.value}'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
    }
  });
}
