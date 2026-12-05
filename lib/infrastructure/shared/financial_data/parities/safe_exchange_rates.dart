import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:html/parser.dart' as html;
import 'package:rational/rational.dart';

import '../financial_data_client.dart';
import '../../../../application/shared/financial_data/parities.dart';
import '../../../../domain/shared/financial_data/data_provider.dart';

/// One unit of the foreign currency in CNY, without rounding an inverse quote.
typedef SafeParity = ParityRow;

class SafeExchangeRates implements ParitySource {
  SafeExchangeRates(this._client);
  final FinancialDataClient _client;
  @override
  DataProvider get provider => DataProvider.safe;
  static final _uri = Uri.https(
    'www.safe.gov.cn',
    '/AppStructured/hlw/RMBQuery.do',
  );
  static const _codes = {
    '美元': 'USD',
    '港元': 'HKD',
    '日元': 'JPY',
    '欧元': 'EUR',
    '英镑': 'GBP',
    '新加坡元': 'SGD',
    '韩元': 'KRW',
    '泰铢': 'THB',
    '澳元': 'AUD',
  };

  /// Inclusive calendar dates. Empty means the source explicitly reports no data.
  @override
  Future<List<SafeParity>> fetch({
    required DateTime from,
    required DateTime through,
  }) async {
    final start = DateTime.utc(from.year, from.month, from.day);
    final end = DateTime.utc(through.year, through.month, through.day);
    if (end.isBefore(start) || end.difference(start).inDays > 366) {
      throw ArgumentError('Invalid SAFE query range');
    }
    String iso(DateTime date) => date.toIso8601String().substring(0, 10);
    final bytes = await _client.queryForm(_uri, {
      'startDate': iso(start),
      'endDate': iso(end),
      'queryYN': 'true',
    });
    final page = html.parse(utf8.decode(bytes));
    final table = page.querySelector('table#InfoTable');
    if (table == null) {
      if (page
          .querySelectorAll('#queryshow #menu2')
          .any((e) => e.children.isEmpty && e.text.trim() == '没有查询到符合条件的数据!')) {
        return const [];
      }
      throw const FormatException('Missing SAFE parity table');
    }
    final rows = table.querySelectorAll('tr');
    final headers =
        rows.firstOrNull
            ?.querySelectorAll('th')
            .map((e) => e.text.trim())
            .toList() ??
        [];
    final columns = {
      for (var i = 0; i < headers.length; i++) i: ?_codes[headers[i]],
    };
    final dayIndex = headers.indexOf('日期');
    if (dayIndex < 0 ||
        headers.where((h) => h == '日期').length != 1 ||
        columns.isEmpty ||
        columns.values.toSet().length != columns.length ||
        rows.length < 2) {
      throw const FormatException('Invalid SAFE parity table');
    }
    final result = <SafeParity>[];
    final dates = <DateTime>{};
    final hundred = Rational.fromInt(100);
    for (final row in rows.skip(1)) {
      final cells = row.querySelectorAll('td');
      if (cells.length != headers.length) {
        throw const FormatException('Malformed SAFE parity row');
      }
      final text = cells[dayIndex].text.trim();
      final date = DateTime.tryParse('${text}T00:00:00Z');
      if (date == null ||
          iso(date) != text ||
          date.isBefore(start) ||
          date.isAfter(end) ||
          !dates.add(date)) {
        throw const FormatException('Invalid SAFE parity date');
      }
      for (final entry in columns.entries) {
        final raw = cells[entry.key].text.trim();
        if (raw.isEmpty || raw == '-') continue;
        final value = Decimal.tryParse(raw);
        final reverse = entry.value == 'KRW' || entry.value == 'THB';
        result.add((
          currency: entry.value,
          date: date,
          cnyPerUnit: value == null || value <= Decimal.zero
              ? null
              : reverse
              ? hundred / value.toRational()
              : value.toRational() / hundred,
        ));
      }
    }
    if (result.isEmpty) {
      throw const FormatException(
        'No usable SAFE quotes in the returned table',
      );
    }
    return List.unmodifiable(result);
  }
}
