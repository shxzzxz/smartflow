import 'dart:convert';
import 'package:decimal/decimal.dart';
import '../../../../application/shared/financial_data/market_sources.dart';

typedef GetBytes = Future<List<int>> Function(Uri);

typedef SecuritySymbol = ({String market, String code});
typedef PriceDateRange = ({DateTime start, DateTime end});
typedef TradeObservation = ({Decimal price, DateTime tradedAt});
typedef DailyObservation = ({DateTime day, Decimal price});

String _isoDay(DateTime d) => d.toIso8601String().substring(0, 10);
DateTime? _date(String text) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) return null;
  final day = DateTime.tryParse('${text}T00:00:00Z');
  return day != null && _isoDay(day) == text ? day : null;
}

DailyObservation? _row(Object? date, Object? value, PriceDateRange range) {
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

class EastmoneyPrices implements TradeSource, CloseSource {
  @override
  bool coversClose(String market) => market == 'sh' || market == 'sz';
  EastmoneyPrices({required this.getBytes});
  final GetBytes getBytes;
  @override
  DataProvider get provider => DataProvider.eastmoney;
  @override
  int get batchSize => 1;
  String _secid(SecuritySymbol i) => '${i.market == 'sh' ? 1 : 0}.${i.code}';
  Future<String?> securityName(String marketId, String code) async {
    final d = _data(
      await getBytes(
        Uri.https('push2.eastmoney.com', '/api/qt/stock/get', {
          'secid': '$marketId.$code',
          'fields': 'f57,f58',
        }),
      ),
    );
    final name = d?['f58'];
    return d?['f57'] == code && name is String && name.trim().isNotEmpty
        ? name
        : null;
  }

  @override
  Future<Map<SecuritySymbol, TradeObservation>> latestTrades(
    List<SecuritySymbol> instruments,
  ) async {
    final result = <SecuritySymbol, TradeObservation>{};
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
  Future<List<DailyObservation>> dailyCloses(
    SecuritySymbol i,
    PriceDateRange range,
  ) async {
    if (i.market != 'sh' && i.market != 'sz') return [];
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

class TencentPrices implements TradeSource, CloseSource {
  @override
  bool coversClose(String market) => market == 'sh' || market == 'sz';
  TencentPrices({required this.getBytes});
  final GetBytes getBytes;
  @override
  DataProvider get provider => DataProvider.tencent;
  @override
  int get batchSize => 50;
  @override
  Future<Map<SecuritySymbol, TradeObservation?>> latestTrades(
    List<SecuritySymbol> instruments,
  ) async {
    final keys = {for (final i in instruments) '${i.market}${i.code}': i};
    final text = latin1.decode(
      await getBytes(Uri.https('qt.gtimg.cn', '/', {'q': keys.keys.join(',')})),
    );
    final result = <SecuritySymbol, TradeObservation?>{};
    final matches = RegExp(r'v_(\w+)="([^"]*)"').allMatches(text);
    if (matches.isEmpty) throw const FormatException('缺少成交报价数据');
    for (final match in matches) {
      final i = keys[match[1]], f = match[2]!.split('~');
      if (i == null || match[2]!.isEmpty) continue;
      if (f.length < 31 || f[2] != i.code || int.tryParse(f[6]) == null) {
        result[i] = null;
        continue;
      }
      if (int.parse(f[6]) <= 0) continue;
      final time = f[30], price = Decimal.tryParse(f[3]);
      if (price == null || !RegExp(r'^\d{14}$').hasMatch(time)) {
        result[i] = null;
        continue;
      }
      final t = DateTime.tryParse(
        '${time.substring(0, 8)}T${time.substring(8)}+0800',
      );
      result[i] = t == null ? null : (price: price, tradedAt: t);
    }
    return result;
  }

  @override
  Future<List<DailyObservation>> dailyCloses(
    SecuritySymbol i,
    PriceDateRange range,
  ) async {
    if (i.market != 'sh' && i.market != 'sz') return [];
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

class EastmoneyFundProfile implements NavSource {
  EastmoneyFundProfile({required this.getBytes});
  final GetBytes getBytes;
  @override
  DataProvider get provider => DataProvider.eastmoneyFund;
  Future<String?> _profile(String code) async {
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

  Future<String?> fundName(String code) async {
    final profile = await _profile(code);
    return profile == null
        ? null
        : RegExp(r'var\s+fS_name\s*=\s*"([^"]+)"').firstMatch(profile)?[1];
  }

  @override
  Future<List<DailyObservation>> unitNavs(
    String shareCode,
    PriceDateRange range,
  ) async {
    final text = await _profile(shareCode);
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
              DateTime.fromMillisecondsSinceEpoch(
                d['x'] as int,
                isUtc: true,
              ).add(const Duration(hours: 8)),
            ),
            d['y'],
            range,
          ),
    ];
  }
}
