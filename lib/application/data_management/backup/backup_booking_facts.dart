import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import 'backup_models.dart';

/// Validate the units of stored amounts, without replaying any transaction.
void validateBackupBookingFacts(
  BackupSnapshot snapshot, {
  required Currency baseCurrency,
}) {
  final needed = <Object?, Set<Currency>>{};
  final stored = <Object?, Set<Currency>>{};
  Currency currency(BackupJson row) {
    final code = row['currencyCode'];
    if (code is String) {
      for (final c in Currency.values) {
        if (code == c.code) return c;
      }
    }
    throw BackupValidationException('备份包含无效的币种：$code');
  }

  for (final table in [BackupTables.accounts, BackupTables.amortizationPlans]) {
    for (final row in snapshot.rows(table)) {
      currency(row);
    }
  }
  for (final row in snapshot.rows(BackupTables.transactions)) {
    needed[row['id']] = {baseCurrency, currency(row)};
  }
  for (final table in [BackupTables.entries, BackupTables.transactionLines]) {
    for (final row in snapshot.rows(table)) {
      final units = needed[row['transactionId']];
      if (units == null) {
        throw BackupValidationException('备份 $table 存在没有交易的金额。');
      }
      units.add(currency(row));
    }
  }
  for (final row in snapshot.rows(BackupTables.transactionBookingRates)) {
    final unit = currency(row);
    final id = row['transactionId'];
    final rate = row['rate'];
    if (needed[id]?.contains(unit) != true ||
        !(stored[id] ??= {}).add(unit) ||
        rate is! String ||
        (unit == baseCurrency && rate != '1')) {
      throw BackupValidationException('交易 $id 的入账汇率记录无效。');
    }
    try {
      BookingRates.decodeRate(rate);
    } on FormatException {
      throw BackupValidationException('交易 $id 的 ${unit.code} 汇率不是规范的正有理数。');
    }
  }
  for (final entry in needed.entries) {
    if (entry.value.length != stored[entry.key]?.length) {
      throw BackupValidationException('交易 ${entry.key} 缺少入账汇率。');
    }
  }
}
