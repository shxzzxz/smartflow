import '../backup_models.dart';

/// Frozen v22 backup / v72 SQLite activity codes and moving-average rounding.
/// Backfill only derived fields; existing transactions and balances stay intact.
List<BackupJson> investmentBalancesV23(Iterable<BackupJson> activities) {
  final rows = activities.toList();
  for (final r in rows) {
    if ([
          'id',
          'accountId',
          'productId',
          'venue',
          'kind',
        ].any((k) => r[k] is! String) ||
        [
          'occurredAt',
          'amountMinor',
          'quantityMicros',
        ].any((k) => r[k] is! int)) {
      throw const BackupValidationException('投资活动字段无效，无法回填持仓成本');
    }
  }
  rows.sort((a, b) {
    final c = (a['occurredAt'] as int).compareTo(b['occurredAt'] as int);
    return c != 0 ? c : (a['id'] as String).compareTo(b['id'] as String);
  });
  final balances = <(String, String, String), (int, int)>{};
  return rows.map((r) {
    final key = (
      r['accountId'] as String,
      r['productId'] as String,
      r['venue'] as String,
    );
    var (quantity, cost) = balances[key] ?? (0, 0);
    final n = r['quantityMicros'] as int;
    var basis = 0;
    switch (r['kind']) {
      case 'opening' || 'buy':
        quantity += n;
        cost += r['amountMinor'] as int;
      case 'sell':
        if (n <= 0 || n > quantity) {
          throw const BackupValidationException('历史卖出数量超过持仓');
        }
        final q = BigInt.from(quantity);
        basis = ((BigInt.from(cost) * BigInt.from(n) + q ~/ BigInt.two) ~/ q)
            .toInt();
        quantity -= n;
        cost -= basis;
      case 'interest' || 'dividend':
        break;
      default:
        throw const BackupValidationException('未知投资活动类型');
    }
    balances[key] = (quantity, cost);
    return {
      ...r,
      'quantityAfterMicros': quantity,
      'costAfterMinor': cost,
      'saleBasisMinor': basis,
    };
  }).toList();
}
