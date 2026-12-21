import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  Widget page(Widget child, {bool reduce = false}) => MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Center(child: child),
      ),
    ),
  );
  testWidgets(
    'anchor geometry is stable and capped counters keep their true semantics',
    (tester) async {
      final semantics = tester.ensureSemantics();
      Future<void> count(int n) => tester.pumpWidget(
        page(
          SfBadge.count(count: n, child: const SizedBox(width: 28, height: 24)),
        ),
      );
      await count(0);
      expect(find.text('0'), findsNothing);
      final bounds = tester.getRect(find.byType(SfBadge));
      await count(100);
      await tester.pumpAndSettle();
      expect(find.text('99+'), findsOneWidget);
      expect(find.bySemanticsLabel('100'), findsOneWidget);
      expect(tester.getRect(find.byType(SfBadge)), bounds);
      await count(126);
      await tester.pump();
      expect(find.text('99+'), findsOneWidget);
      expect(find.bySemanticsLabel('126'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      semantics.dispose();
    },
  );
  testWidgets(
    'reduced motion preserves loading and determinate semantics without ticking',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        page(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SfProgressIndicator.circular(),
              SfProgressIndicator.linear(),
              SfProgressIndicator.dots(),
              SfBadge.dot(pulse: true),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpWidget(
        page(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SfProgressIndicator.circular(),
              SfProgressIndicator.linear(value: .42, semanticsLabel: '下载'),
              SfProgressIndicator.dots(),
              SfBadge.dot(pulse: true),
            ],
          ),
          reduce: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('加载中'), findsNWidgets(2));
      expect(tester.getSemantics(find.bySemanticsLabel('下载')).value, '42%');
      expect(tester.binding.hasScheduledFrame, isFalse);
      semantics.dispose();
    },
  );
  testWidgets(
    'long banners expand, collapse and dismiss while short banners stay flat',
    (tester) async {
      bool? expanded;
      var closed = false;
      Widget banner(String message) => page(
        SizedBox(
          width: 230,
          child: SfBanner(
            message: message,
            collapsedLines: 1,
            onExpandedChanged: (v) => expanded = v,
            onClose: () => closed = true,
            action: SfButton(label: '重试', onPressed: () {}),
          ),
        ),
      );
      await tester.pumpWidget(banner('完成'));
      expect(find.byTooltip('展开'), findsNothing);
      await tester.pumpWidget(banner('测试内容很长，超出一行。' * 5));
      await tester.pumpAndSettle();
      final height = tester.getSize(find.byType(SfBanner)).height;
      await tester.tap(find.byTooltip('展开'));
      await tester.pumpAndSettle();
      expect(expanded, true);
      expect(tester.getSize(find.byType(SfBanner)).height, greaterThan(height));
      await tester.tap(find.byTooltip('收起'));
      await tester.pumpAndSettle();
      expect(expanded, false);
      await tester.tap(find.byTooltip('关闭'));
      expect(closed, true);
    },
  );
}
