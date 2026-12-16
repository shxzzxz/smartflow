import 'package:flutter/material.dart';
import 'package:rational/rational.dart';
import 'package:smartflow/application/shared/financial_data/cross_rate.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';

/// A null override follows the dated reference. Confirmed and historical rates stay pinned.
class BookingRateField extends StatelessWidget {
  const BookingRateField({
    super.key,
    required this.original,
    required this.base,
    required this.quote,
    required this.pinned,
    required this.onChanged,
    this.historical = false,
    this.compact = false,
  });
  final Money original;
  final Currency base;
  final CrossRate? quote;
  final Rational? pinned;
  final bool historical;
  final bool compact;
  final ValueChanged<Rational?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (original.currency == base) return const SizedBox.shrink();
    final unit = original.currency;
    final rate = pinned ?? quote?.rate;
    final converted = rate == null || (compact && original.minorUnits == 0)
        ? null
        : BookingRates(base, {unit: rate}).book(original).baseAmount;
    final colors = Theme.of(context).colorScheme;
    if (compact) {
      return TextButton(
        key: const ValueKey('booking-base-amount'),
        style: TextButton.styleFrom(
          foregroundColor: colors.onSurfaceVariant,
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: original.minorUnits > 0 ? () => _edit(context) : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                '${base.prefix}${converted?.format() ?? '—'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.appTextStyles.formSupporting,
              ),
            ),
            const Icon(Icons.edit_outlined, size: 14),
          ],
        ),
      );
    }
    return Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            key: const ValueKey('booking-base-amount'),
            style: TextButton.styleFrom(
              foregroundColor: colors.onSurfaceVariant,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: original.minorUnits == 0 ? null : () => _edit(context),
            child: Text(
              converted == null
                  ? '设置 ${base.code} 本位币金额'
                  : '${converted.format()} ${base.code}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
          if (pinned != null && quote != null)
            TextButton(
              onPressed: () => onChanged(null),
              child: const Text('采用参考汇率'),
            ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    var text = '';
    final key = GlobalKey<FormState>();
    final currentRate = pinned ?? quote?.rate;
    final currentAmount = currentRate == null
        ? ''
        : BookingRates(base, {
            original.currency: currentRate,
          }).book(original).baseAmount.abs().format();
    text = currentAmount;
    final currencyLabel = compact ? base.prefix : base.code;
    final chosen = await showDialog<({Rational? rate})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('设置本位币金额（$currencyLabel）'),
        content: Form(
          key: key,
          child: TextFormField(
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            initialValue: currentAmount,
            decoration: InputDecoration(labelText: currencyLabel),
            onChanged: (v) => text = v,
            validator: (v) {
              final amount = Money.tryParse(v, currency: base);
              return amount == null || amount.minorUnits <= 0
                  ? '请输入有效正数'
                  : null;
            },
          ),
        ),
        actions: [
          if (compact && pinned != null && quote != null)
            TextButton(
              onPressed: () => Navigator.pop(ctx, (rate: null)),
              child: const Text('采用参考汇率'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                final amount = Money.parse(text, currency: base);
                Navigator.pop(ctx, (
                  rate: BookingRates.confirmedRate(original.abs(), amount),
                ));
              }
            },
            child: const Text('确认'),
          ),
        ],
      ),
    );
    if (chosen != null && context.mounted) onChanged(chosen.rate);
  }
}
