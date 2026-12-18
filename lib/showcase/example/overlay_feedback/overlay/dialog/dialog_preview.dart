import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

import '../overlay_preview.dart';

class DialogPlayground extends StatefulWidget {
  const DialogPlayground({super.key});

  @override
  State<DialogPlayground> createState() => _DialogPlaygroundState();
}

class _DialogPlaygroundState extends State<DialogPlayground> {
  var _alignment = SfDialogAlignment.auto;
  var _material = SfSurfaceFinish.auto;
  var _count = 2;
  var _icon = false;
  var _loading = false;
  var _barrier = true;
  var _back = true;

  Future<String?> _open(BuildContext context) => showSfDialog<String>(
    context: context,
    alignment: _alignment,
    barrierDismissible: _barrier,
    backDismissible: _back,
    useRootNavigator: false,
    builder: (context) => SfDialog(
      style: SfDialogStyle(material: _material),
      icon: _icon
          ? Icon(
              Icons.cloud_upload_outlined,
              color: Theme.of(context).colorScheme.primary,
              size: AppSpacing.space32,
            )
          : null,
      title: '保存修改？',
      description: '保存后，其他设备也能看到最新内容。',
      primaryAction: SfDialogAction(
        label: '确认',
        loading: _loading,
        onPressed: () => Navigator.pop(context, '已确认'),
      ),
      secondaryAction: _count >= 2
          ? SfDialogAction(label: '取消', onPressed: () => Navigator.pop(context))
          : null,
      neutralAction: _count == 3
          ? SfDialogAction(
              label: '放弃修改',
              tone: SfActionTone.danger,
              onPressed: () => Navigator.pop(context, '已放弃修改'),
            )
          : null,
    ),
  );

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: OverlayPreview(open: _open),
    controls: [
      ShowcaseChoice(
        label: '呈现位置',
        property: 'alignment',
        value: _alignment,
        options: const {
          SfDialogAlignment.auto: '自动',
          SfDialogAlignment.center: '居中',
          SfDialogAlignment.bottom: '底部悬浮',
        },
        onChanged: (value) => setState(() => _alignment = value),
      ),
      ShowcaseChoice(
        label: '材质',
        property: 'style.material',
        value: _material,
        options: overlayMaterials,
        onChanged: (value) => setState(() => _material = value),
      ),
      ShowcaseChoice(
        label: '操作数量',
        value: _count,
        options: const {1: '单按钮', 2: '双按钮', 3: '三按钮'},
        onChanged: (value) => setState(() {
          _count = value;
          if (value == 1) _loading = false;
        }),
      ),
      ShowcaseToggle(
        label: '顶部图标',
        property: 'icon',
        value: _icon,
        onChanged: (v) => setState(() => _icon = v),
      ),
      if (_count > 1)
        ShowcaseToggle(
          label: '主操作加载中',
          property: 'primaryAction.loading',
          value: _loading,
          onChanged: (v) => setState(() => _loading = v),
        ),
      ShowcaseToggle(
        label: '点击遮罩关闭',
        property: 'barrierDismissible',
        value: _barrier,
        onChanged: (v) => setState(() => _barrier = v),
      ),
      ShowcaseToggle(
        label: '系统返回关闭',
        property: 'backDismissible',
        value: _back,
        onChanged: (v) => setState(() => _back = v),
      ),
    ],
  );
}

class DialogPreview extends StatelessWidget {
  const DialogPreview({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space12,
    children: [
      OverlayPreview(
        label: '基础提示',
        open: (context) => showSfDialog<String>(
          context: context,
          useRootNavigator: false,
          builder: (context) => SfDialog(
            icon: Icon(
              Icons.check_circle_outline,
              color: Theme.of(context).colorScheme.primary,
              size: AppSpacing.space40,
            ),
            title: '已保存',
            primaryAction: SfDialogAction(
              label: '知道了',
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
      ),
      OverlayPreview(
        label: '危险操作',
        open: (context) async {
          final confirmed = await showSfConfirmDialog(
            context: context,
            useRootNavigator: false,
            title: '删除草稿？',
            description: '删除后将无法恢复。',
            confirmLabel: '删除',
            confirmTone: SfActionTone.danger,
          );
          return confirmed ? '已删除草稿' : null;
        },
      ),
      OverlayPreview(
        label: '文本输入',
        open: (context) => showSfInputDialog(
          context: context,
          useRootNavigator: false,
          title: '重命名',
          initialValue: '我的收藏',
          hintText: '请输入名称',
          maxLength: 20,
          validator: (value) =>
              value == null || value.trim().isEmpty ? '请填写名称' : null,
        ),
      ),
      OverlayPreview(
        label: '列表选择',
        open: (context) => showSfDialog<String>(
          context: context,
          useRootNavigator: false,
          builder: (context) => SfDialog(
            title: '提醒频率',
            child: Column(
              children: [
                for (final label in ['每天', '每周', '每月'])
                  ListTile(
                    title: Text(label),
                    onTap: () => Navigator.pop(context, label),
                  ),
              ],
            ),
          ),
        ),
      ),
      OverlayPreview(
        label: '自定义操作区',
        open: (context) => showSfDialog<String>(
          context: context,
          useRootNavigator: false,
          builder: (context) => SfDialog(
            title: '发送反馈',
            description: '这次体验怎么样？',
            footer: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final (label, icon) in const [
                  ('不满意', Icons.sentiment_dissatisfied),
                  ('一般', Icons.sentiment_neutral),
                  ('满意', Icons.sentiment_satisfied),
                ])
                  SfIconButton(
                    icon: Icon(icon),
                    tooltip: label,
                    onPressed: () => Navigator.pop(context, label),
                  ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
