import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  testWidgets('renders analysis heading, action, and content', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfCard(
            title: '预算趋势',
            description: '本月',
            onTitleTap: () => tapped = true,
            titleActionIcon: Icons.chevron_right,
            trailing: const Text('设置'),
            child: const Text('图表'),
          ),
        ),
      ),
    );

    expect(find.text('预算趋势'), findsOneWidget);
    expect(find.text('本月'), findsOneWidget);
    expect(find.text('设置'), findsOneWidget);
    expect(find.text('图表'), findsOneWidget);

    await tester.tap(find.text('预算趋势'));
    expect(tapped, isTrue);
  });

  testWidgets(
    'stacks long title and independent action when width is limited',
    (tester) async {
      var titleTaps = 0;
      var actionTaps = 0;
      const title = '较长的分组标题应在窄屏保留独立操作入口';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SizedBox(
                width: 280,
                child: SfCard(
                  title: title,
                  onTitleTap: () => titleTaps++,
                  trailing: TextButton(
                    onPressed: () => actionTaps++,
                    child: const Text('查看全部'),
                  ),
                  child: const Text('内容'),
                ),
              ),
            ),
          ),
        ),
      );
      expect(
        tester.getTopLeft(find.text('查看全部')).dy,
        greaterThan(tester.getBottomLeft(find.text(title)).dy),
      );
      await tester.tap(find.text('查看全部'));
      expect(actionTaps, 1);
      expect(titleTaps, 0);
      await tester.tap(find.text(title));
      expect(titleTaps, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
