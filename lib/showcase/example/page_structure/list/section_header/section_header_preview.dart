import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

enum _HeaderTrailing { none, count, action }

class SectionHeaderPlayground extends StatefulWidget {
  const SectionHeaderPlayground({super.key});
  @override
  State<SectionHeaderPlayground> createState() =>
      _SectionHeaderPlaygroundState();
}

class _SectionHeaderPlaygroundState extends State<SectionHeaderPlayground> {
  var _description = true, _leading = true, _long = false, _tap = true;
  var _trailing = _HeaderTrailing.action;

  @override
  Widget build(BuildContext context) => ShowcaseTabbedPlayground(
    preview: Material(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadius.radiusXl),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space12),
        child: SfSectionHeader(
          title: _long ? '家庭成员的账户显示与通知偏好设置' : '账户设置',
          description: _description ? '优先显示常用账户' : null,
          leading: _leading ? const Icon(Icons.account_balance_outlined) : null,
          onTap: _tap ? () => showcaseMessage(context, '打开账户设置') : null,
          trailing: switch (_trailing) {
            _HeaderTrailing.none => null,
            _HeaderTrailing.count => const Text('12 项'),
            _HeaderTrailing.action => SfIconButton(
              icon: const Icon(Icons.refresh),
              tooltip: '重置设置',
              onPressed: () => showcaseMessage(context, '已重置设置'),
            ),
          },
        ),
      ),
    ),
    common: [
      ShowcaseToggle(
        label: '长标题',
        property: 'title',
        value: _long,
        onChanged: (v) => setState(() => _long = v),
      ),
      ShowcaseToggle(
        label: '辅助说明',
        property: 'description',
        value: _description,
        onChanged: (v) => setState(() => _description = v),
      ),
    ],
    appearance: [
      ShowcaseToggle(
        label: '前置图标',
        property: 'leading',
        value: _leading,
        onChanged: (v) => setState(() => _leading = v),
      ),
      ShowcaseChoice(
        label: '尾部内容',
        property: 'trailing',
        value: _trailing,
        options: const {
          _HeaderTrailing.none: '无',
          _HeaderTrailing.count: '数量',
          _HeaderTrailing.action: '图标按钮',
        },
        onChanged: (value) => setState(() => _trailing = value),
      ),
    ],
    interaction: [
      ShowcaseToggle(
        label: '点击标题',
        property: 'onTap',
        value: _tap,
        onChanged: (v) => setState(() => _tap = v),
      ),
    ],
  );
}

class SectionHeaderPreview extends StatelessWidget {
  const SectionHeaderPreview({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space20,
    children: [
      showcaseGroup('标准标题', [
        const SfSectionHeader(title: '交易设置'),
        const SfSectionHeader(title: '备份设置', description: '每天自动备份本地数据'),
        const SfSectionHeader(title: '历史持仓', trailing: Text('12 项')),
      ]),
      showcaseGroup('操作与辅助内容', [
        SfSectionHeader(
          title: '账户设置',
          description: '优先显示常用账户',
          trailing: SfButton(
            label: '编辑',
            style: const SfButtonStyle.borderless(),
            onPressed: () => showcaseMessage(context, '编辑账户'),
          ),
        ),
        SfSectionHeader(
          title: '通知管理',
          leading: const Icon(Icons.notifications_outlined),
          trailing: SfIconButton(
            tooltip: '重置通知设置',
            icon: const Icon(Icons.refresh),
            onPressed: () => showcaseMessage(context, '已重置通知设置'),
          ),
          onTap: () => showcaseMessage(context, '打开通知管理'),
        ),
      ]),
      showcaseGroup('长标题与大字号', [
        const SfSectionHeader(
          title: '已经归档的家庭投资账户及历史持仓记录',
          description: '过去 12 个月已归档的投融资账户',
          leading: Icon(Icons.history),
          trailing: Text('12 项'),
        ),
      ]),
    ],
  );
}
