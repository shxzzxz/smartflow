import 'package:flutter/widgets.dart';

@immutable
class SfBottomNavigationLayout {
  const SfBottomNavigationLayout({
    required this.contentInset,
    required this.floatingActionInset,
  });

  static const none = SfBottomNavigationLayout(
    contentInset: 0,
    floatingActionInset: 0,
  );

  /// 一级页面滚动内容需要额外避让的底部距离。
  final double contentInset;

  /// 页面悬浮按钮需要额外抬升的距离。
  final double floatingActionInset;

  @override
  bool operator ==(Object other) {
    return other is SfBottomNavigationLayout &&
        other.contentInset == contentInset &&
        other.floatingActionInset == floatingActionInset;
  }

  @override
  int get hashCode => Object.hash(contentInset, floatingActionInset);
}

/// 由 App Shell 下发的底部导航覆盖层布局。
///
/// 页面只消费避让尺寸，不感知经典或毛玻璃等具体导航样式。页面脱离 Shell
/// 单独使用时退化为不需要额外避让的普通布局。
class SfBottomNavigationLayoutScope extends InheritedWidget {
  const SfBottomNavigationLayoutScope({
    required this.layout,
    required super.child,
    super.key,
  });

  final SfBottomNavigationLayout layout;

  static SfBottomNavigationLayout of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<SfBottomNavigationLayoutScope>()
            ?.layout ??
        SfBottomNavigationLayout.none;
  }

  @override
  bool updateShouldNotify(SfBottomNavigationLayoutScope oldWidget) {
    return layout != oldWidget.layout;
  }
}
