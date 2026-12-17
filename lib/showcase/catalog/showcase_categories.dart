import 'package:flutter/material.dart';
import 'showcase_example.dart';

const showcaseCategoryGroups = ['设计基础', '基础组件', '业务组件', '功能组合'];

const showcaseCategoryEntries = <ShowcaseCategory>[
  ShowcaseCategory(
    id: 'foundation',
    title: '视觉规范',
    group: '设计基础',
    description: '主题、色彩、排版、间距、圆角与动效',
    icon: Icons.palette_outlined,
  ),
  ShowcaseCategory(
    id: 'display',
    title: '基础展示',
    group: '基础组件',
    description: '表面、卡片、指标、标签与辅助信息',
    icon: Icons.layers_outlined,
  ),
  ShowcaseCategory(
    id: 'actions',
    title: '按钮与操作',
    group: '基础组件',
    description: '按钮、图标按钮、悬浮按钮与分段按钮',
    icon: Icons.add_circle_outline_rounded,
  ),
  ShowcaseCategory(
    id: 'selection',
    title: '选择控件',
    group: '基础组件',
    description: '开关、单选、复选、胶囊与网格选择',
    icon: Icons.check_rounded,
  ),
  ShowcaseCategory(
    id: 'forms',
    title: '输入与表单',
    group: '基础组件',
    description: '字段、表单行、校验与搜索',
    icon: Icons.edit_outlined,
  ),
  ShowcaseCategory(
    id: 'pickers',
    title: '选择器',
    group: '基础组件',
    description: '树形、级联、日期与时间选择',
    icon: Icons.account_tree_outlined,
  ),
  ShowcaseCategory(
    id: 'charts',
    title: '图表',
    group: '基础组件',
    description: '折线、柱状、环形与图表容器',
    icon: Icons.bar_chart_rounded,
  ),
  ShowcaseCategory(
    id: 'overlay',
    title: '对话框与面板',
    group: '基础组件',
    description: '确认、输入与底部面板',
    icon: Icons.web_asset_outlined,
  ),
  ShowcaseCategory(
    id: 'menus',
    title: '菜单',
    group: '基础组件',
    description: '命令菜单、选择菜单与触发器',
    icon: Icons.more_horiz_rounded,
  ),
  ShowcaseCategory(
    id: 'feedback',
    title: '反馈与状态',
    group: '基础组件',
    description: '提示、状态、进度与空状态',
    icon: Icons.notifications_none_rounded,
  ),
  ShowcaseCategory(
    id: 'navigation',
    title: '页面导航',
    group: '基础组件',
    description: '页头、页签、月份与底部导航',
    icon: Icons.navigation_outlined,
  ),
  ShowcaseCategory(
    id: 'containers',
    title: '布局与容器',
    group: '基础组件',
    description: '滑动操作与列表项手势',
    icon: Icons.view_quilt_outlined,
  ),
  ShowcaseCategory(
    id: 'layout',
    title: '页面布局与列表',
    group: '基础组件',
    description: '页面背景、概览卡片、分组列表与分隔线',
    icon: Icons.view_agenda_outlined,
  ),
  ShowcaseCategory(
    id: 'settings',
    title: '设置项',
    group: '基础组件',
    description: '即时配置、整行点击与禁用',
    icon: Icons.settings_outlined,
  ),
  ShowcaseCategory(
    id: 'finance',
    title: '金额与财务信息',
    group: '业务组件',
    description: '金额、账单、现金流与动态记录',
    icon: Icons.account_balance_wallet_outlined,
  ),
  ShowcaseCategory(
    id: 'transactions',
    title: '交易展示与录入',
    group: '业务组件',
    description: '交易行、日分组、列表与金额录入',
    icon: Icons.receipt_long_outlined,
  ),
  ShowcaseCategory(
    id: 'identity',
    title: '业务标识',
    group: '业务组件',
    description: '业务图标、账户端点与标签',
    icon: Icons.category_outlined,
  ),
  ShowcaseCategory(
    id: 'objectPickers',
    title: '业务对象选择',
    group: '业务组件',
    description: '账户、分类、账本与图标选择',
    icon: Icons.filter_alt_outlined,
  ),
  ShowcaseCategory(
    id: 'analytics',
    title: '统计与分析组合',
    group: '业务组件',
    description: '分类进度与财务分析组合',
    icon: Icons.analytics_outlined,
  ),
  ShowcaseCategory(
    id: 'credit',
    title: '信贷计划组合',
    group: '功能组合',
    description: '贷款字段、条款、还款计划与汇总',
    icon: Icons.payments_outlined,
  ),
  ShowcaseCategory(
    id: 'insurance',
    title: '保险展示组合',
    group: '功能组合',
    description: '成员、保单与保障责任',
    icon: Icons.health_and_safety_outlined,
  ),
];

final showcaseCategories = [
  for (final category in showcaseCategoryEntries) category.title,
];
