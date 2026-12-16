import 'package:remixicon/remixicon.dart';
import 'package:smartflow/design_system/widget/navigation/app_bottom_navigation_bar.dart';

/// 路径标识目的地，列表顺序只决定显示位置。
const bottomNavigationDestinations = <AppBottomNavigationDestination<String>>[
  AppBottomNavigationDestination(
    value: '/',
    label: '首页',
    icon: RemixIcons.home_4_line,
    selectedIcon: RemixIcons.home_4_fill,
  ),
  AppBottomNavigationDestination(
    value: '/calendar',
    label: '日历',
    icon: RemixIcons.calendar_line,
    selectedIcon: RemixIcons.calendar_fill,
  ),
  AppBottomNavigationDestination(
    value: '/account',
    label: '资产',
    icon: RemixIcons.wallet_3_line,
    selectedIcon: RemixIcons.wallet_3_fill,
  ),
  AppBottomNavigationDestination(
    value: '/investment',
    label: '理财',
    icon: RemixIcons.line_chart_line,
    selectedIcon: RemixIcons.line_chart_fill,
  ),
  AppBottomNavigationDestination(
    value: '/statistics',
    label: '统计',
    icon: RemixIcons.pie_chart_line,
    selectedIcon: RemixIcons.pie_chart_fill,
  ),
  AppBottomNavigationDestination(
    value: '/profile',
    label: '我的',
    icon: RemixIcons.user_3_line,
    selectedIcon: RemixIcons.user_3_fill,
  ),
];
