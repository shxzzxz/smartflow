import 'dart:convert';
import 'package:rational/rational.dart';
import 'package:drift/drift.dart';
import '../../../../domain/shared/financial_data/data_provider.dart';
import '../../../../application/shared/financial_data/exchange_rate_app_service.dart';
import '../../../../domain/shared/financial_data/quote_currency.dart';
import '../../../database/app_database.dart';

/// Device-local replaceable public data; not part of settings or logical backup.
class DriftExchangeQuoteStore implements ExchangeQuoteStore {
  DriftExchangeQuoteStore(this.db);
  final AppDatabase db;
  static const _key = 'cache.financial_data.safe_parity';
  SimpleSelectStatement<$AppMetadataTable, AppMetadataRow> _query() =>
      db.select(db.appMetadata)..where((r) => r.key.equals(_key));
  ExchangeQuoteSnapshot _decode(AppMetadataRow? row) {
    if (row == null) return (checkedAt: null, quotes: const {});
    final data = jsonDecode(row.value) as Map<String, dynamic>;
    final quotes = <QuoteCurrency, ExchangeQuote>{};
    for (final item in (data['rates'] as Map<String, dynamic>).entries) {
      final c = QuoteCurrency.parse(item.key),
          v = item.value as Map<String, dynamic>;
      quotes[c] = (
        currency: c,
        date: DateTime.parse(v['date'] as String),
        source: DataProvider.values.firstWhere(
          (p) => p.code == (v['source'] ?? 'safe'),
        ),
        cnyPerUnit: Rational(
          BigInt.parse(v['numerator'] as String),
          BigInt.parse(v['denominator'] as String),
        ),
      );
    }
    return (
      checkedAt: DateTime.parse(data['checkedAt'] as String),
      quotes: Map.unmodifiable(quotes),
    );
  }

  @override
  Future<ExchangeQuoteSnapshot> read() async =>
      _decode(await _query().getSingleOrNull());
  @override
  Stream<ExchangeQuoteSnapshot> watch() =>
      _query().watchSingleOrNull().map(_decode);
  @override
  Future<void> merge(List<ExchangeQuote> quotes, DateTime checkedAt) =>
      db.transaction(() async {
        final old = await read(), merged = {...old.quotes};
        for (final q in quotes) {
          final previous = merged[q.currency];
          if (previous == null ||
              q.date.isAfter(previous.date) ||
              q.date == previous.date &&
                  !(old.checkedAt?.isAfter(checkedAt) ?? false)) {
            merged[q.currency] = q;
          }
        }
        final latest =
            old.checkedAt != null && old.checkedAt!.isAfter(checkedAt)
            ? old.checkedAt!
            : checkedAt;
        final data = jsonEncode({
          'checkedAt': latest.toUtc().toIso8601String(),
          'rates': {
            for (final q in merged.values)
              q.currency.code: {
                'date': q.date.toIso8601String(),
                'source': q.source.code,
                'numerator': q.cnyPerUnit.numerator.toString(),
                'denominator': q.cnyPerUnit.denominator.toString(),
              },
          },
        });
        await db
            .into(db.appMetadata)
            .insertOnConflictUpdate(
              AppMetadataCompanion.insert(
                key: _key,
                value: data,
                updatedAt: Value(latest),
              ),
            );
      });
}
