import 'dart:convert';
import 'dart:io';
import 'package:decimal/decimal.dart';
import '../../application/investment/quote_query.dart';

typedef GetBytes = Future<List<int>> Function(Uri);

Duration? _retryAfter(String? value) {
  if (value == null) return null;
  final n = int.tryParse(value);
  if (n != null && n >= 0) return Duration(seconds: n);
  try {
    final d = HttpDate.parse(value).difference(DateTime.now().toUtc());
    return d.isNegative ? Duration.zero : d;
  } on FormatException {
    return null;
  } on HttpException {
    return null;
  }
}

Future<List<int>> marketGet(Uri uri) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    return await (() async {
      final request = await client.getUrl(uri);
      final r = await request.close();
      if (r.statusCode == 429) {
        throw QuoteThrottled(_retryAfter(r.headers.value('retry-after')));
      }
      if (r.statusCode != 200) throw const HttpException('报价源暂不可用');
      final bytes = <int>[];
      await for (final chunk in r) {
        if (bytes.length + chunk.length > 4 * 1024 * 1024) {
          throw const FormatException('报价响应过大');
        }
        bytes.addAll(chunk);
      }
      return bytes;
    })().timeout(const Duration(seconds: 10));
  } on HttpException catch (e) {
    if ({'push2.eastmoney.com', 'push2his.eastmoney.com'}.contains(uri.host) &&
        e.message.toLowerCase().contains(
          'connection closed before full header',
        )) {
      throw const QuoteThrottled();
    }
    rethrow;
  } finally {
    client.close(force: true);
  }
}

String _isoDay(DateTime d) => d.toIso8601String().substring(0, 10);
DateTime? _date(String text) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) return null;
  final day = DateTime.tryParse('${text}T00:00:00Z');
  return day != null && _isoDay(day) == text ? day : null;
}

DailyPrice? _row(Object? date, Object? value, DateRange range) {
  final day = _date('$date'), price = Decimal.tryParse('$value');
  if (day == null ||
      price == null ||
      price <= Decimal.zero ||
      day.isBefore(range.start) ||
      day.isAfter(range.end)) {
    return null;
  }
  return (day: day, price: price);
}

Map? _data(List<int> bytes) {
  final json = jsonDecode(utf8.decode(bytes));
  if (json is! Map || !json.containsKey('data')) {
    throw const FormatException('缺少行情数据字段');
  }
  final data = json['data'];
  if (data != null && data is! Map) throw const FormatException('行情数据结构无效');
  return data as Map?;
}

class EastmoneyQuotes implements TradeSource, CloseSource {
  EastmoneyQuotes({this.getBytes = marketGet});
  final GetBytes getBytes;
  @override
  String get name => '东方财富';
  @override
  String get limitGroup => 'eastmoney_push2';
  @override
  int get batchSize => 1;
  String _secid(QuoteInstrument i) => '${i.market == 'sh' ? 1 : 0}.${i.code}';
  @override
  Future<Map<QuoteInstrument, LastTrade>> latestTrades(
    List<QuoteInstrument> instruments,
  ) async {
    final result = <QuoteInstrument, LastTrade>{};
    for (final i in instruments) {
      final d = _data(
        await getBytes(
          Uri.https('push2.eastmoney.com', '/api/qt/stock/get', {
            'secid': _secid(i),
            'fields': 'f43,f47,f57,f59,f86',
          }),
        ),
      );
      if (d == null || d['f57'] != i.code || d['f43'] == '-') continue;
      final volume = d['f47'];
      if (volume is! num || volume <= 0) continue;
      if (d['f43'] is! int || d['f86'] is! int || d['f59'] is! int) {
        throw const FormatException('成交报价字段无效');
      }
      final digits = d['f59'] as int;
      if (digits < 0 || digits > 8) continue;
      result[i] = (
        price: Decimal.fromInt(d['f43'] as int).shift(-digits),
        tradedAt: DateTime.fromMillisecondsSinceEpoch(
          (d['f86'] as int) * 1000,
          isUtc: true,
        ),
      );
    }
    return result;
  }

  @override
  Future<List<DailyPrice>> dailyCloses(
    QuoteInstrument i,
    DateRange range,
  ) async {
    final d = _data(
      await getBytes(
        Uri.https('push2his.eastmoney.com', '/api/qt/stock/kline/get', {
          'secid': _secid(i),
          'klt': '101',
          'fqt': '0',
          'beg': _isoDay(range.start).replaceAll('-', ''),
          'end': _isoDay(range.end).replaceAll('-', ''),
          'fields1': 'f1,f2,f3,f4,f5,f6',
          'fields2': 'f51,f52,f53',
        }),
      ),
    );
    if (d == null || d['code'] != i.code) return [];
    final rows = d['klines'];
    if (rows is! List) throw const FormatException('缺少日线');
    return [
      for (final row in rows.whereType<String>().map((s) => s.split(',')))
        if (row.length >= 3) ?_row(row[0], row[2], range),
    ];
  }
}

class TencentQuotes implements TradeSource, CloseSource {
  TencentQuotes({this.getBytes = marketGet});
  final GetBytes getBytes;
  @override
  String get name => '腾讯财经';
  @override
  String get limitGroup => 'tencent_quotes';
  @override
  int get batchSize => 50;
  @override
  Future<Map<QuoteInstrument, LastTrade>> latestTrades(
    List<QuoteInstrument> instruments,
  ) async {
    final keys = {for (final i in instruments) '${i.market}${i.code}': i};
    final text = latin1.decode(
      await getBytes(Uri.https('qt.gtimg.cn', '/', {'q': keys.keys.join(',')})),
    );
    final result = <QuoteInstrument, LastTrade>{};
    for (final match in RegExp(r'v_(\w+)="([^"]*)"').allMatches(text)) {
      final i = keys[match[1]], f = match[2]!.split('~');
      if (i == null || f.length < 31 || f[2] != i.code) continue;
      if ((int.tryParse(f[6]) ?? 0) <= 0) continue;
      final time = f[30], price = Decimal.tryParse(f[3]);
      if (price == null || !RegExp(r'^\d{14}$').hasMatch(time)) continue;
      final t = DateTime.tryParse(
        '${time.substring(0, 8)}T${time.substring(8)}+0800',
      );
      if (t != null) result[i] = (price: price, tradedAt: t);
    }
    return result;
  }

  @override
  Future<List<DailyPrice>> dailyCloses(
    QuoteInstrument i,
    DateRange range,
  ) async {
    final key = '${i.market}${i.code}';
    final d = _data(
      await getBytes(
        Uri.https(
          'proxy.finance.qq.com',
          '/ifzqgtimg/appstock/app/newfqkline/get',
          {
            'param':
                '$key,day,${_isoDay(range.start)},${_isoDay(range.end)},640,',
          },
        ),
      ),
    );
    final symbol = d?[key];
    if (symbol == null) return [];
    if (symbol is! Map || symbol['day'] is! List) {
      throw const FormatException('缺少不复权日线');
    }
    return [
      for (final row in (symbol['day'] as List).whereType<List>())
        if (row.length >= 3) ?_row(row[0], row[2], range),
    ];
  }
}

class FundNavQuotes implements NavSource {
  FundNavQuotes({this.getBytes = marketGet});
  final GetBytes getBytes;
  @override
  String get name => '天天基金';
  @override
  String get limitGroup => 'fund_profile';
  Future<String?> profile(String code) async {
    if (!RegExp(r'^\d{6}$').hasMatch(code)) return null;
    final text = utf8.decode(
      await getBytes(
        Uri.https('fund.eastmoney.com', '/pingzhongdata/$code.js'),
      ),
    );
    return RegExp('var\\s+fS_code\\s*=\\s*["\']$code["\']').hasMatch(text)
        ? text
        : null;
  }

  @override
  Future<List<DailyPrice>> unitNavs(String shareCode, DateRange range) async {
    final text = await profile(shareCode);
    if (text == null) return [];
    final raw = RegExp(
      r'var\s+Data_netWorthTrend\s*=\s*(\[[^;]*?\])\s*;',
    ).firstMatch(text)?[1];
    if (raw == null) return [];
    final rows = jsonDecode(raw);
    if (rows is! List) throw const FormatException('净值字段无效');
    return [
      for (final d in rows.whereType<Map>())
        if (d['x'] is int)
          ?_row(
            _isoDay(
              quoteDay(
                DateTime.fromMillisecondsSinceEpoch(d['x'] as int, isUtc: true),
              ),
            ),
            d['y'],
            range,
          ),
    ];
  }
}
