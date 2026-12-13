import 'dart:convert';
import 'package:decimal/decimal.dart';
import 'package:html/parser.dart' as html;
import '../../../../application/shared/financial_data/security_data.dart';
import '../financial_data_client.dart' show FinancialReadBytes;

/// AKShare-compatible upstream requests. Remote JavaScript is parsed as data,
/// never evaluated. Exchange routing always uses the supplied reference.
class EastmoneySecurityData extends SecurityDataSource {
  EastmoneySecurityData({required this.getBytes});
  final FinancialReadBytes getBytes;
  @override
  DataProvider get provider => DataProvider.eastmoney;

  bool _mainland(SecurityRef ref) =>
      RegExp(r'^\d{6}$').hasMatch(ref.code) &&
      (ref.exchange == SecurityExchange.sse ||
          ref.exchange == SecurityExchange.szse);
  String _secid(SecurityRef ref) =>
      '${ref.exchange == SecurityExchange.sse ? 1 : 0}.${ref.code}';

  Future<Map?> _json(Uri uri) async {
    final root = _decodeDecimalJson(utf8.decode(await getBytes(uri)));
    if (root is! Map || !root.containsKey('data')) {
      throw const FormatException('Missing source data');
    }
    if (root['rc'] != null && root['rc'] != 0) {
      throw const FormatException('Source rejected query');
    }
    final data = root['data'];
    if (data != null && data is! Map) {
      throw const FormatException('Invalid source data');
    }
    return data as Map?;
  }

  Future<Map?> _stock(
    SecurityRef ref, {
    String? marketId,
    bool nameOnly = false,
  }) => _json(
    Uri.https('push2.eastmoney.com', '/api/qt/stock/get', {
      'secid': marketId == null ? _secid(ref) : '$marketId.${ref.code}',
      'fltt': '2',
      'invt': '2',
      'fields': nameOnly
          ? 'f57,f58'
          : 'f43,f44,f45,f46,f47,f48,f57,f58,f60,f127,f189',
    }),
  );

  @override
  Future<Observation<StockInfo>> getStockInfo(StockRef ref) async {
    final marketId = _stockInfoMarketId(ref);
    if (marketId == null) return const Observation.unsupported();
    final mainland = _mainland(ref);
    final data = await _stock(ref, marketId: marketId, nameOnly: !mainland);
    if (data == null) return const Observation.absent();
    if (data['f57'] != ref.code || _text(data['f58']) == null) {
      throw const FormatException('Stock identity mismatch');
    }
    return Observation.found(
      StockInfo(
        ref: ref,
        name: _text(data['f58'])!,
        industry: mainland ? _text(data['f127']) : null,
        listedOn: mainland ? _compactDate(data['f189']) : null,
      ),
    );
  }

  String? _stockInfoMarketId(StockRef ref) {
    if (_mainland(ref)) {
      return ref.exchange == SecurityExchange.sse ? '1' : '0';
    }
    if (ref.exchange == SecurityExchange.hkex) {
      return RegExp(r'^\d{5}$').hasMatch(ref.code) ? '116' : null;
    }
    if (!RegExp(r'^[A-Z][A-Z0-9.-]{0,9}$').hasMatch(ref.code)) return null;
    return switch (ref.exchange) {
      SecurityExchange.nasdaq => '105',
      SecurityExchange.nyse => '106',
      SecurityExchange.amex => '107',
      _ => null,
    };
  }

  @override
  Future<Observation<SecurityQuote<StockRef>>> getStockQuote(
    StockRef ref,
  ) async {
    if (!_mainland(ref)) return const Observation.unsupported();
    final data = await _stock(ref);
    if (data == null) return const Observation.absent();
    if (data['f57'] != ref.code) {
      throw const FormatException('Stock identity mismatch');
    }
    return _quote(ref, data, stock: true);
  }

  Observation<SecurityQuote<R>> _quote<R extends SecurityRef>(
    R ref,
    Map data, {
    bool stock = false,
    bool etf = false,
  }) {
    final last = _decimal(data[stock ? 'f43' : 'f2'], positive: true);
    final previous = _decimal(data[stock ? 'f60' : 'f18'], positive: true);
    if (last == null && previous == null) {
      return const Observation.unavailable(reason: 'source_price_missing');
    }
    final volume = _decimal(data[stock ? 'f47' : 'f5']);
    return Observation.found(
      SecurityQuote(
        ref: ref,
        lastPrice: last,
        previousClose: previous,
        // AKShare fund_etf_em.py: f124 is 更新时间, Unix seconds. This
        // identifies a quote update, not the time of its last transaction.
        time: etf ? _snapshotTime(data['f124']) : null,
        // The upstream field sets do not contain a verified quote currency.
        // An exchange may list securities in more than one currency.
        open: _decimal(data[stock ? 'f46' : 'f17'], positive: true),
        high: _decimal(data[stock ? 'f44' : 'f15'], positive: true),
        low: _decimal(data[stock ? 'f45' : 'f16'], positive: true),
        volume: volume == null
            ? null
            : (value: volume, unit: VolumeUnit.sourceUnit),
        turnover: _decimal(data[stock ? 'f48' : 'f6']),
      ),
    );
    // stock_ask_bid_em.py requests f86 but does not map or explain it.
    // fund_lof_em.py does not expose an update time. Neither is inferred.
  }

  @override
  Future<Observation<SecurityQuote<ExchangeFundRef>>> getExchangeFundQuote(
    ExchangeFundRef ref,
  ) async {
    if (!_mainland(ref)) return const Observation.unsupported();
    // Complete ETF and LOF universes are read before confirming a miss.
    for (final fs in const [
      'b:MK0021,b:MK0022,b:MK0023,b:MK0024,b:MK0827',
      'b:MK0404,b:MK0405,b:MK0406,b:MK0407',
    ]) {
      final etf = fs.startsWith('b:MK0021');
      var seen = 0;
      for (var page = 1; ; page++) {
        final data = await _json(
          Uri.https(
            etf ? 'push2delay.eastmoney.com' : '88.push2.eastmoney.com',
            '/api/qt/clist/get',
            {
              'pn': '$page',
              'pz': '100',
              'po': '1',
              'np': '1',
              'fid': 'f12',
              'fltt': '2',
              'invt': '2',
              'fs': fs,
              'fields':
                  'f2,f5,f6,f12,f13,f14,f15,f16,f17,f18${etf ? ',f124' : ''}',
            },
          ),
        );
        if (data == null || data['total'] is! int) {
          throw const FormatException('Missing fund universe');
        }
        final total = data['total'] as int;
        final raw = data['diff'];
        final List rows;
        if (raw is List) {
          rows = raw;
        } else if (raw is Map) {
          rows = raw.values.toList();
        } else if (total == 0 && raw == null) {
          rows = [];
        } else {
          throw const FormatException('Invalid fund universe');
        }
        for (final row in rows) {
          if (row is! Map) throw const FormatException('Invalid fund row');
          if (row['f12'] == ref.code &&
              '${row['f13']}' ==
                  (ref.exchange == SecurityExchange.sse ? '1' : '0')) {
            return _quote(ref, row, etf: etf);
          }
        }
        seen += rows.length;
        if (seen >= total) break;
        if (rows.isEmpty || page >= 100) {
          throw const FormatException('Incomplete fund universe');
        }
      }
    }
    // Only ETF/LOF were checked: absence from those lists does not establish
    // that every other exchange fund category is absent.
    return const Observation.unsupported();
  }

  @override
  Future<Observation<FundInfo>> getFundInfo(FundRef ref) async {
    if (!RegExp(r'^\d{6}$').hasMatch(ref.code)) {
      return const Observation.unsupported();
    }
    if (ref is ExchangeFundRef && !_mainland(ref)) {
      return const Observation.unsupported();
    }
    final document = html.parse(
      utf8.decode(
        await getBytes(
          Uri.https('fundf10.eastmoney.com', '/jbgk_${ref.code}.html'),
        ),
      ),
    );
    final fields = <String, String>{};
    for (final row in document.querySelectorAll('table tr')) {
      final cells = row.querySelectorAll('th,td');
      for (var i = 0; i + 1 < cells.length; i += 2) {
        fields[cells[i].text.trim()] = cells[i + 1].text.trim();
      }
    }
    final code = fields['基金代码'];
    if (code == null || !RegExp('^${ref.code}(?:\\D|\$)').hasMatch(code)) {
      throw const FormatException('Fund identity mismatch');
    }
    final name = _text(fields['基金简称']);
    if (name == null) throw const FormatException('Missing fund name');
    final established = RegExp(
      r'\d{4}-\d{2}-\d{2}',
    ).firstMatch(fields['成立日期/规模'] ?? fields['成立日期'] ?? '')?.group(0);
    return Observation.found(
      FundInfo(
        ref: ref,
        name: name,
        fullName: _text(fields['基金全称']),
        fundType: _text(fields['基金类型']),
        manager: _text(fields['基金管理人']),
        custodian: _text(fields['基金托管人']),
        establishedOn: _date(established),
        benchmark: _text(fields['业绩比较基准']),
        annualFeeDescriptions: AnnualFeeDescriptions(
          management: _text(fields['管理费率']),
          custody: _text(fields['托管费率']),
          salesService: _text(fields['销售服务费率']),
        ),
      ),
    );
  }

  @override
  Future<Observation<OffExchangeFundNav>> getLatestOffExchangeFundNav(
    OffExchangeFundRef ref,
  ) async {
    if (!RegExp(r'^\d{6}$').hasMatch(ref.code)) {
      return const Observation.unsupported();
    }
    final text = utf8.decode(
      await getBytes(
        Uri.https('fund.eastmoney.com', '/pingzhongdata/${ref.code}.js'),
      ),
    );
    if (!RegExp(
      'var\\s+fS_code\\s*=\\s*["\']${ref.code}["\']',
    ).hasMatch(text)) {
      throw const FormatException('Fund identity mismatch');
    }
    final raw = _variable(text, 'Data_netWorthTrend');
    if (raw == null) return const Observation.unsupported();
    final rows = _decodeDecimalJson(raw);
    if (rows is! List) throw const FormatException('Invalid NAV history');
    String? bestDay, bestNav, dailyReturn;
    for (final row in rows) {
      if (row is! Map || row['x'] is! int) continue;
      final nav = _decimal(row['y'], positive: true);
      if (nav == null) continue;
      final day = _shanghaiDay(row['x'] as int);
      if (bestDay != null && day.compareTo(bestDay) <= 0) continue;
      bestDay = day;
      bestNav = nav;
      dailyReturn = _decimal(row['equityReturn'], signed: true);
    }
    if (bestDay == null) {
      return const Observation.unavailable(reason: 'source_nav_missing');
    }
    String? accumulated;
    final accumulatedRaw = _variable(text, 'Data_ACWorthTrend');
    if (accumulatedRaw != null) {
      final rows = _decodeDecimalJson(accumulatedRaw);
      if (rows is! List) {
        throw const FormatException('Invalid accumulated NAV history');
      }
      for (final row in rows) {
        if (row is List &&
            row.length >= 2 &&
            row[0] is int &&
            _shanghaiDay(row[0] as int) == bestDay) {
          accumulated = _decimal(row[1], positive: true);
        }
      }
    }
    return Observation.found(
      OffExchangeFundNav(
        ref: ref,
        navDate: bestDay,
        unitNav: bestNav!,
        accumulatedNav: accumulated,
        dailyReturnPct: dailyReturn,
      ),
    );
  }
}

String? _text(Object? value) {
  if (value is! String ||
      value.trim().isEmpty ||
      value.trim() == '--' ||
      value.trim() == '-') {
    return null;
  }
  return value.trim();
}

String? _decimal(Object? value, {bool positive = false, bool signed = false}) {
  final parts = '$value'.toLowerCase().split('e');
  var parsed = Decimal.tryParse(parts.first);
  if (parts.length == 2 && parsed != null) {
    final exponent = int.tryParse(parts.last);
    if (exponent == null || exponent.abs() > 100) return null;
    parsed = parsed.shift(exponent);
  } else if (parts.length > 2) {
    return null;
  }
  if (parsed == null ||
      positive && parsed <= Decimal.zero ||
      !signed && parsed < Decimal.zero) {
    return null;
  }
  return parsed.toString();
}

String? _date(String? value) {
  if (value == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    return null;
  }
  final date = DateTime.tryParse('${value}T00:00:00Z');
  return date?.toIso8601String().substring(0, 10) == value ? value : null;
}

String? _compactDate(Object? value) {
  final text = '$value';
  return RegExp(r'^\d{8}$').hasMatch(text)
      ? _date(
          '${text.substring(0, 4)}-${text.substring(4, 6)}-${text.substring(6)}',
        )
      : null;
}

QuoteTime? _snapshotTime(Object? value) {
  final seconds = int.tryParse('$value');
  // Zero is a missing marker; reject millisecond timestamps and values outside
  // the four-digit ISO calendar instead of silently assigning the wrong unit.
  if (seconds == null || seconds <= 0 || seconds > 253402300799) return null;
  return (
    at: DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
    kind: QuoteTimeKind.snapshot,
  );
}

String? _variable(String text, String name) =>
    RegExp('var\\s+$name\\s*=\\s*(\\[[^;]*?\\])\\s*;').firstMatch(text)?[1];
String _shanghaiDay(int milliseconds) => DateTime.fromMillisecondsSinceEpoch(
  milliseconds,
  isUtc: true,
).add(const Duration(hours: 8)).toIso8601String().substring(0, 10);

// dart:convert decodes fractional JSON numbers through binary double. Quote
// numeric tokens first, keeping strings and integer identifiers untouched.
Object? _decodeDecimalJson(String text) => jsonDecode(
  text.replaceAllMapped(
    RegExp(r'"(?:[^"\\]|\\.)*"|-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?'),
    (match) {
      final token = match[0]!;
      return !token.startsWith('"') &&
              (token.contains('.') || token.toLowerCase().contains('e'))
          ? jsonEncode(token)
          : token;
    },
  ),
);
