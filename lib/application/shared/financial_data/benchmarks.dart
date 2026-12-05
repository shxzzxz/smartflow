import '../../../domain/shared/financial_data/data_provider.dart';
export '../../../domain/shared/financial_data/data_provider.dart';

enum BenchmarkSeries {
  lpr1y,
  lpr5y,
  shortLoan,
  longLoan;

  bool get isLpr => this == lpr1y || this == lpr5y;
  DateTime get historyStart =>
      isLpr ? DateTime.utc(2019, 8, 20) : DateTime.utc(1991, 4, 21);
}

class BenchmarkPoint {
  const BenchmarkPoint({
    required this.type,
    required this.date,
    required this.ratePpm,
    required this.source,
  });
  final BenchmarkSeries type;
  final DateTime date;
  final int ratePpm;
  final DataProvider source;
}

enum BenchmarkIssue { noHistory, unavailable, conflict }

typedef BenchmarkResult = ({List<BenchmarkPoint> rows, BenchmarkIssue? issue});

/// Known observations constrain the returned history. Sources contradicting
/// them or omitting the most recent anchor do not establish coverage.
typedef BenchmarkRateHistory =
    Future<Map<BenchmarkSeries, BenchmarkResult>> Function(
      Map<BenchmarkSeries, DateTime> starts,
      DateTime through,
      Map<BenchmarkSeries, Map<DateTime, int>> known,
    );
