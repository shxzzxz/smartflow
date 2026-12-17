import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

import '../header_stage.dart';

class PageHeaderPreviews extends StatefulWidget {
  const PageHeaderPreviews({super.key});

  @override
  State<PageHeaderPreviews> createState() => _PageHeaderPreviewsState();
}

class _PageHeaderPreviewsState extends State<PageHeaderPreviews> {
  var _accountFilter = 0;
  var _assetViewId = 'daily';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space24,
    children: [
      headerExample(
        context,
        '返回与页面名称',
        AppPageHeader(
          title: '账户详情',
          onBack: () => showcaseMessage(context, '返回'),
          actions: [
            AppHeaderIconButton(
              icon: RemixIcons.edit_line,
              tooltip: '编辑账户',
              onPressed: () => showcaseMessage(context, '编辑账户'),
            ),
            headerMenu(context),
          ],
        ),
      ),

      headerExample(
        context,
        '整屏居中与自适应账户筛选',
        AppPageHeader.custom(
          showBackButton: false,
          singleRow: true,
          singleRowTitleAlignment: AppHeaderTitleAlignment.page,
          leading: AppHeaderSelectButton<String>(
            label: _assetViewId == 'default' ? '默认' : '日常收支与长期规划',
            tooltip: '切换视图',
            value: _assetViewId,
            onChanged: (id) => setState(() => _assetViewId = id),
            options: const [
              AppSelectOption(value: 'default', label: '默认'),
              AppSelectOption(value: 'daily', label: '日常收支与长期规划'),
            ],
            actions: [
              AppPopupMenuAction(
                label: '新建',
                onPressed: () => showcaseMessage(context, '新建视图'),
              ),
              AppPopupMenuAction(
                label: '管理',
                onPressed: () => showcaseMessage(context, '管理视图'),
              ),
            ],
          ),
          titleContent: SfSegmentedButton<int>(
            header: true,
            overflow: SfSegmentOverflow.menu,
            segments: const [
              SfSegment(value: 0, label: '全部'),
              SfSegment(value: 1, label: '资产'),
              SfSegment(value: 2, label: '负债'),
            ],
            selected: _accountFilter,
            onChanged: (value) => setState(() => _accountFilter = value),
          ),
          actions: [
            AppHeaderIconButton(
              icon: RemixIcons.contract_up_down_line,
              tooltip: '折叠分组',
              compact: true,
              onPressed: () => showcaseMessage(context, '折叠分组'),
            ),
            AppHeaderIconButton(
              icon: RemixIcons.add_line,
              tooltip: '新建账户',
              compact: true,
              onPressed: () => showcaseMessage(context, '新建账户'),
            ),
            headerMenu(context),
          ],
        ),
      ),

      headerExample(
        context,
        '页面名称与保存',
        AppPageHeader(
          title: '编辑账户',
          onBack: () => showcaseMessage(context, '返回'),
          actions: [
            AppHeaderTextButton(
              label: '保存',
              onPressed: () => showcaseMessage(context, '保存'),
            ),
          ],
        ),
      ),
      headerExample(
        context,
        '长标题与禁用状态',
        AppPageHeader(
          title: '二级页标题文案很长时会省略',
          subtitle: '页面说明文案',
          onBack: () => showcaseMessage(context, '返回'),
          actions: const [
            AppHeaderIconButton(
              icon: RemixIcons.delete_bin_line,
              tooltip: '暂不可删除',
              onPressed: null,
            ),
          ],
        ),
      ),
    ],
  );
}
