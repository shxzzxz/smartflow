import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rational/rational.dart';
import 'package:smartflow/application/shared/financial_data/observation.dart';
import 'package:smartflow/domain/shared/financial_data/quote_currency.dart';
import 'package:smartflow/infrastructure/shared/financial_data/financial_data_client.dart';
import 'package:smartflow/application/shared/financial_data/parity_queries.dart';
import 'package:smartflow/infrastructure/shared/financial_data/parities/safe_exchange_rates.dart';

void main() {
  final day = DateTime.utc(2026, 12, 1);
  const header =
      '<tr><th>韩元</th><th>日期</th><th>日元</th><th>泰铢</th><th>美元</th></tr>';
  String table(String rows) => '<table id="InfoTable">$header$rows</table>';
  Future<List<SafeParity>> fetch(String body) => SafeExchangeRates(
    FinancialDataClient(
      transport: (r) async {
        expect(r.uri.host, 'www.safe.gov.cn');
        expect(Uri.splitQueryString(r.form!), {
          'queryYN': 'true',
          'startDate': '2026-12-01',
          'endDate': '2026-12-01',
        });
        return utf8.encode(body);
      },
    ),
  ).fetch(from: day, through: day);
  test(
    'SAFE uses named columns, exact inverse quotes and leaves missing rates absent',
    () async {
      final rates = await fetch(
        table(
          '<tr><td>19871</td><td>2026-12-01</td><td>4.1921</td><td>507.78</td><td>-</td></tr>',
        ),
      );
      expect(rates.every((r) => r.date == day), isTrue);
      expect(
        {for (final r in rates) r.currency: r.cnyPerUnit},
        {
          'KRW': Rational.fromInt(100, 19871),
          'JPY': Rational.fromInt(41921, 1000000),
          'THB': Rational.fromInt(10000, 50778),
        },
      );
    },
  );
  test('only a genuine no-results page is a successful empty query', () async {
    expect(
      await fetch(
        '<div id="queryshow"><div id="menu2">没有查询到符合条件的数据!</div></div>',
      ),
      isEmpty,
    );
    for (final body in [
      '<script>"没有查询到符合条件的数据!"</script>',
      '<p>Unavailable</p>',
      table(''),
      table(
        '<tr><td>-</td><td>2026-12-01</td><td>-</td><td>-</td><td>-</td></tr>',
      ),
      table('<tr><td>1</td></tr>'),
      table(
        '<tr><td>1</td><td>2026-12-02</td><td>4</td><td>5</td><td>6</td></tr>',
      ),
    ]) {
      await expectLater(fetch(body), throwsFormatException);
    }
  });
  test(
    'a corrupt quote does not discard valid currencies in the same publication',
    () async {
      final source = SafeExchangeRates(
        FinancialDataClient(
          transport: (_) async => utf8.encode(
            table(
              '<tr><td>0</td><td>2026-12-01</td><td>4</td><td>5</td><td>6</td></tr>',
            ),
          ),
        ),
      );
      final results = await ParityQueries(
        source,
        now: () => day,
      ).latestCnyParities({QuoteCurrency.krw, QuoteCurrency.jpy});
      expect(results[QuoteCurrency.krw]!.status, ObservationStatus.unavailable);
      expect(
        results[QuoteCurrency.jpy]!.value!.cnyPerUnit,
        Rational.fromInt(4, 100),
      );
    },
  );
  test(
    'latest parities are independent, dated, sourced; earlier-window failure retains recent results',
    () async {
      var calls = 0;
      final query = ParityQueries(
        SafeExchangeRates(
          FinancialDataClient(
            spacing: Duration.zero,
            transport: (r) async {
              calls++;
              if (calls > 1) throw const FormatException('offline');
              return utf8.encode(
                '<table id="InfoTable"><tr><th>日期</th><th>美元</th><th>日元</th></tr>'
                '<tr><td>2026-11-27</td><td>710</td><td>-</td></tr>'
                '<tr><td>2026-11-26</td><td>700</td><td>4</td></tr></table>',
              );
            },
          ),
        ),
        now: () => DateTime.utc(2026, 11, 30, 2),
      );
      final rows = await query.latestCnyParities({
        QuoteCurrency.usd,
        QuoteCurrency.jpy,
        QuoteCurrency.gbp,
      });
      expect(rows[QuoteCurrency.usd]!.value?.date, DateTime.utc(2026, 11, 27));
      expect(rows[QuoteCurrency.jpy]!.value?.date, DateTime.utc(2026, 11, 26));
      expect(rows[QuoteCurrency.jpy]!.value?.source, DataProvider.safe);
      expect(rows[QuoteCurrency.gbp]!.status, ObservationStatus.unavailable);
      expect(calls, 2);
    },
  );
}
