import 'rate_fields.dart';

import '../../../../application/shared/financial_data/benchmarks.dart';

extension on BenchmarkSeries {
  String get eastmoney => switch (this) {
    BenchmarkSeries.lpr1y => 'LPR1Y',
    BenchmarkSeries.lpr5y => 'LPR5Y',
    BenchmarkSeries.shortLoan => 'RATE_1',
    BenchmarkSeries.longLoan => 'RATE_2',
  };
  String? get chinamoney => switch (this) {
    BenchmarkSeries.lpr1y => '1Y',
    BenchmarkSeries.lpr5y => '5Y',
    _ => null,
  };
}

/// A missing value invalidates this series for the consumer's requested period,
/// not the observations of the other series on the same day.
typedef BenchmarkObservation = ({
  DateTime date,
  Map<BenchmarkSeries, int?> ppm,
});

BenchmarkObservation _observation(
  DateTime date,
  Map<String, dynamic> row,
  Map<BenchmarkSeries, String> fields,
) {
  int? read(String key) {
    try {
      return ratePercentToPpm(row[key]);
    } on FormatException {
      return null;
    }
  }

  return (
    date: date,
    ppm: {for (final entry in fields.entries) entry.key: read(entry.value)},
  );
}

class BenchmarkRates {
  BenchmarkRates(this._get);
  final ReferenceRateJsonGet _get;

  Future<List<BenchmarkObservation>> eastmoney(
    Iterable<BenchmarkSeries> series,
    DateTime from,
    DateTime through,
  ) async {
    final fields = {for (final s in series) s: s.eastmoney};
    final rows = <BenchmarkObservation>[];
    final seen = <DateTime>{};
    int? count;
    var pages = 1;
    for (var page = 1; page <= pages; page++) {
      final json = rateObject(
        await _get(
          Uri.https('datacenter-web.eastmoney.com', '/api/data/v1/get', {
            'reportName': 'RPTA_WEB_RATE',
            'columns': 'TRADE_DATE,${fields.values.join(',')}',
            'filter':
                "(TRADE_DATE>='${referenceRateDateText(from)}')(TRADE_DATE<='${referenceRateDateText(through)}')",
            'sortColumns': 'TRADE_DATE',
            'sortTypes': '1',
            'pageNumber': '$page',
            'pageSize': '500',
          }),
        ),
      );
      if (json['success'] != true || json['code'] != 0) {
        throw const FormatException('Eastmoney rate request failed');
      }
      final result = rateObject(json['result']);
      final total = result['count'],
          totalPages = result['pages'],
          data = result['data'];
      if (total is! int ||
          total < 0 ||
          totalPages is! int ||
          totalPages < 1 ||
          totalPages > 100 ||
          data is! List ||
          (count != null && (total != count || totalPages != pages))) {
        throw const FormatException('Invalid Eastmoney pagination');
      }
      count = total;
      pages = totalPages;
      for (final raw in data) {
        final row = rateObject(raw),
            date = parseReferenceRateDate(row['TRADE_DATE']);
        if (date.isBefore(from) || date.isAfter(through) || !seen.add(date)) {
          throw const FormatException('Duplicate or out-of-range rate date');
        }
        rows.add(_observation(date, row, fields));
      }
    }
    if (rows.length != count) {
      throw const FormatException('Incomplete Eastmoney rate history');
    }
    return rows..sort((a, b) => a.date.compareTo(b.date));
  }

  Future<List<BenchmarkObservation>> chinamoney(
    Iterable<BenchmarkSeries> series,
    DateTime from,
    DateTime through,
  ) async {
    final fields = {
      for (final s in series)
        s:
            s.chinamoney ??
            (throw ArgumentError('Unsupported ChinaMoney series')),
    };
    final rows = <BenchmarkObservation>[], dates = <DateTime>{};
    var start = from;
    while (!start.isAfter(through)) {
      final yearEnd = DateTime.utc(start.year, 12, 31);
      final stop = yearEnd.isBefore(through) ? yearEnd : through;
      final json = rateObject(
        await _get(
          Uri.https(
            'www.chinamoney.com.cn',
            '/ags/ms/cm-u-bk-currency/LprHis',
            {
              'lang': 'CN',
              'strStartDate': referenceRateDateText(start),
              'strEndDate': referenceRateDateText(stop),
            },
          ),
        ),
      );
      final head = rateObject(json['head']),
          data = rateObject(json['data']),
          records = json['records'];
      if (head['rep_code'] != '200' ||
          (data['message'] ?? '') != '' ||
          data['startDateCN'] != referenceRateDateText(start) ||
          data['endDateCN'] != referenceRateDateText(stop) ||
          records is! List) {
        throw const FormatException('Invalid ChinaMoney rate response');
      }
      for (final raw in records) {
        final row = rateObject(raw),
            date = parseReferenceRateDate(row['showDateCN']);
        if (date.isBefore(start) || date.isAfter(stop) || !dates.add(date)) {
          throw const FormatException('Duplicate or out-of-range rate date');
        }
        rows.add(_observation(date, row, fields));
      }
      start = stop.add(const Duration(days: 1));
    }
    return rows..sort((a, b) => a.date.compareTo(b.date));
  }
}
