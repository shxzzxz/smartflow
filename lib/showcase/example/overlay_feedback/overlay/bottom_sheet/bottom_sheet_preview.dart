import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

import '../overlay_preview.dart';

enum _Presentation { content, fixed, expandable, full }

class BottomSheetPlayground extends StatefulWidget {
  const BottomSheetPlayground({super.key});
  @override
  State<BottomSheetPlayground> createState() => _BottomSheetPlaygroundState();
}

class _BottomSheetPlaygroundState extends State<BottomSheetPlayground> {
  var _mode = _Presentation.content;
  var _material = SfSurfaceFinish.auto;
  var _handle = true;
  var _drag = true;
  var _header = true;
  var _barrier = true;

  Future<String?> _open(BuildContext context) => showSfBottomSheet<String>(
    context: context,
    enableDrag: _drag,
    barrierDismissible: _barrier,
    builder: (context) => SfBottomSheet(
      title: _header ? '选择提醒时间' : null,
      trailing: _header
          ? SfIconButton(
              icon: const Icon(Icons.close),
              tooltip: '关闭',
              onPressed: () => Navigator.pop(context),
            )
          : null,
      material: _material,
      showDragHandle: _handle,
      height: _mode == _Presentation.fixed ? 360 : null,
      heightFactor: _mode == _Presentation.full ? 1 : null,
      expandable: _mode == _Presentation.expandable,
      child: ListView.builder(
        primary: true,
        shrinkWrap: _mode == _Presentation.content,
        itemCount: _mode == _Presentation.content ? 4 : 24,
        itemBuilder: (context, index) {
          final time = '${((index + 8) % 24).toString().padLeft(2, '0')}:00';
          return ListTile(
            leading: const Icon(Icons.access_time_rounded),
            title: Text(time),
            onTap: () => Navigator.pop(context, time),
          );
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: OverlayPreview(open: _open),
    controls: [
      ShowcaseChoice(
        label: '面板高度',
        property: 'height / heightFactor / expandable',
        value: _mode,
        options: const {
          _Presentation.content: '随内容',
          _Presentation.fixed: '固定高度',
          _Presentation.expandable: '可展开',
          _Presentation.full: '最大高度',
        },
        onChanged: (v) => setState(() => _mode = v),
      ),
      ShowcaseChoice(
        label: '材质',
        property: 'material',
        value: _material,
        options: overlayMaterials,
        onChanged: (v) => setState(() => _material = v),
      ),
      ShowcaseToggle(
        label: '标题栏',
        property: 'title / trailing',
        value: _header,
        onChanged: (v) => setState(() => _header = v),
      ),
      ShowcaseToggle(
        label: '拖拽指示条',
        property: 'showDragHandle',
        value: _handle,
        onChanged: (v) => setState(() => _handle = v),
      ),
      ShowcaseToggle(
        label: '下滑关闭',
        property: 'enableDrag',
        value: _drag,
        onChanged: (v) => setState(() => _drag = v),
      ),
      ShowcaseToggle(
        label: '点击遮罩关闭',
        property: 'barrierDismissible',
        value: _barrier,
        onChanged: (v) => setState(() => _barrier = v),
      ),
    ],
  );
}

class BottomSheetPreview extends StatelessWidget {
  const BottomSheetPreview({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space12,
    children: [
      OverlayPreview(
        label: '操作列表',
        open: (context) => showSfBottomSheet<String>(
          context: context,
          builder: (_) => const SfBottomSheet<String>.actions(
            title: '草稿操作',
            items: [
              SfSheetAction(
                value: '已复制',
                label: '复制',
                icon: Icons.copy_rounded,
              ),
              SfSheetAction(
                value: '已分享',
                label: '分享',
                icon: Icons.share_outlined,
                enabled: false,
              ),
              SfSheetAction(
                value: '已删除',
                label: '删除',
                icon: Icons.delete_outline,
                tone: SfActionTone.danger,
              ),
            ],
          ),
        ),
      ),
      OverlayPreview(
        label: '表单面板',
        open: (context) {
          var name = '';
          return showSfBottomSheet<String>(
            context: context,
            builder: (context) => SfBottomSheet(
              title: '新建分组',
              leading: SfButton(
                label: '取消',
                style: SfButtonDefaults.inline,
                onPressed: () => Navigator.pop(context),
              ),
              scrollable: true,
              footer: Padding(
                padding: const EdgeInsets.all(AppSpacing.space16),
                child: SfButton(
                  label: '完成',
                  onPressed: () => Navigator.pop(
                    context,
                    name.trim().isEmpty ? '未命名分组' : name,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.space16),
                child: TextField(
                  autofocus: true,
                  decoration: const InputDecoration(hintText: '分组名称'),
                  onChanged: (v) => name = v,
                ),
              ),
            ),
          );
        },
      ),
    ],
  );
}
