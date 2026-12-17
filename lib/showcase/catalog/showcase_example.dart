import 'package:flutter/material.dart';

/// 目录首页的分类信息，不实例化组件预览。
class ShowcaseCategory {
  const ShowcaseCategory({
    required this.id,
    required this.title,
    required this.group,
    required this.description,
    required this.icon,
  });

  final String id;
  final String title;
  final String group;
  final String description;
  final IconData icon;
}

/// 示例目录的展示契约；预览自行管理状态，不读取用户数据。
class ShowcaseExample {
  const ShowcaseExample({
    required this.id,
    required this.category,
    required this.title,
    required this.componentNames,
    required this.keywords,
    required this.description,
    required this.previewBuilder,
    this.playgroundBuilder,
    this.previewHasHeadings = false,
    this.previewOnPage = false,
  });

  final String id;
  final String category;
  final String title;
  final String componentNames;
  final List<String> keywords;
  final String description;
  final WidgetBuilder previewBuilder;
  final WidgetBuilder? playgroundBuilder;

  /// 分组示例自行提供各组标题。
  final bool previewHasHeadings;

  /// 自带表面或背景的组件直接在页面上预览，避免重复套卡片。
  final bool previewOnPage;

  bool matches(String query) => [
    id,
    category,
    title,
    componentNames,
    description,
    ...keywords,
  ].join(' ').toLowerCase().contains(query.trim().toLowerCase());
}
