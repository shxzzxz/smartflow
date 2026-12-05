import 'benchmarks.dart';
import 'benchmark_queries.dart';
import 'observation.dart';

import '../transaction_runner.dart';
import '../../../core/error/app_exception.dart';
import '../../../domain/shared/financial_data/reference_rate_repository.dart';
import '../../../domain/shared/financial_data/reference_rate.dart';
import 'reference_rate_history.dart';

export '../../../domain/shared/financial_data/reference_rate.dart';
export 'reference_rate_history.dart';

class ReferenceRateAppService {
  ReferenceRateAppService({
    required this.repository,
    required this.benchmarks,
    required this.runner,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final ReferenceRateRepository repository;
  final BenchmarkQueries benchmarks;
  final TransactionRunner runner;
  final DateTime Function() clock;
  final _synchronizations = <_Synchronization>[];

  /// Inspect one source. Inspection never adopts the returned rates.
  Future<Observation<List<ReferenceRate>>> historyFrom(
    QueryTarget target,
    InterestRateType type,
    DateTime from,
    DateTime through,
  ) async {
    if (through.isBefore(from)) {
      throw ArgumentError('Invalid reference rate range');
    }
    if (!type.isFloating) return const Observation.unsupported();
    final provider = target.provider;
    if (provider == null) {
      final rows = (await repository.read(type))
          .where((r) => !r.date.isBefore(from) && !r.date.isAfter(through))
          .toList();
      return rows.isEmpty
          ? const Observation.absent()
          : Observation.found(rows, method: ReadMethod.local);
    }
    final series = _series(type);
    if (!benchmarks.supports(provider, series)) {
      return const Observation.unsupported();
    }
    final result = (await benchmarks.benchmarkRateHistory(
      {series: from},
      through,
      {},
      only: provider,
    ))[series]!;
    return _observations(type, result);
  }

  Observation<List<ReferenceRate>> _observations(
    InterestRateType type,
    BenchmarkResult result,
  ) => switch (result.issue) {
    BenchmarkIssue.noHistory => const Observation.absent(),
    null => Observation.found([
      for (final r in result.rows)
        ReferenceRate(
          type: type,
          date: r.date,
          ratePpm: r.ratePpm,
          source: r.source.code,
        ),
    ]),
    _ => const Observation.unavailable(),
  };

  /// Read-only history; sources are selected per series. No observations are adopted.
  Future<Observation<List<ReferenceRate>>> history(
    InterestRateType type,
    DateTime from,
    DateTime through,
  ) async {
    if (through.isBefore(from)) {
      throw ArgumentError('Invalid reference rate range');
    }
    if (!type.isFloating) return const Observation.unsupported();
    final series = _series(type);
    final local = await repository.read(type);
    final known = {for (final r in local) r.date: r.ratePpm};
    if (local.isNotEmpty && !local.last.date.isBefore(through)) {
      final rows = local
          .where((r) => !r.date.isBefore(from) && !r.date.isAfter(through))
          .toList();
      return rows.isEmpty
          ? const Observation.absent()
          : Observation.found(rows, method: ReadMethod.local);
    }
    final result = (await benchmarks.benchmarkRateHistory(
      {series: from},
      through,
      {series: known},
    ))[series]!;
    return _observations(type, result);
  }

  /// Refresh command: yields the local view before and after adoption.
  Stream<ReferenceRateHistory> refreshHistory(
    List<InterestRateType> types, {
    DateTime? through,
  }) async* {
    final today = referenceDate(through ?? clock());
    final uniqueTypes = types.toSet();
    final local = <ReferenceRate>[];
    final starts = <InterestRateType, DateTime>{};
    for (final type in uniqueTypes) {
      final rows = (await repository.read(
        type,
      )).where((rate) => !rate.date.isAfter(today)).toList();
      local.addAll(rows);
      final latest = rows.lastOrNull?.date;
      if (!today.isBefore(type.historyStart) &&
          (latest == null || latest.isBefore(today))) {
        starts[type] = latest ?? type.historyStart;
      }
    }
    yield ReferenceRateHistory(
      asOf: today,
      rates: local,
      updating: starts.isNotEmpty,
    );
    if (starts.isEmpty) return;
    final results = await _synchronize(starts, today);
    final rates = <ReferenceRate>[];
    for (final type in uniqueTypes) {
      rates.addAll(
        (await repository.read(
          type,
        )).where((rate) => !rate.date.isAfter(today)),
      );
    }
    yield ReferenceRateHistory(
      asOf: today,
      rates: rates,
      failures: {
        for (final entry in results.entries)
          if (entry.value != null) entry.key: entry.value!,
      },
    );
  }

  Future<ReferenceRateResolution> resolveOne(
    InterestRateType type,
    DateTime date,
  ) async => (await resolveMany([type], [date]))[type]!.single;

  Future<List<ReferenceRateResolution>> resolve(
    InterestRateType type,
    List<DateTime> dates,
  ) async => (await resolveMany([type], dates))[type]!;

  /// Every type is resolved for every date. Duplicate types are collapsed;
  /// date order and duplicate dates are preserved within each result list.
  Future<Map<InterestRateType, List<ReferenceRateResolution>>> resolveMany(
    List<InterestRateType> types,
    List<DateTime> dates,
  ) async {
    final uniqueTypes = types.toSet();
    final requested = dates.map(referenceDate).toList();
    if (uniqueTypes.isEmpty || requested.isEmpty) {
      return Map.unmodifiable({
        for (final type in uniqueTypes) type: const <ReferenceRateResolution>[],
      });
    }
    final today = referenceDate(clock());
    final local = <InterestRateType, List<ReferenceRate>>{};
    final needsSync = <InterestRateType, List<bool>>{};
    final starts = <InterestRateType, DateTime>{};
    DateTime? through;
    for (final type in uniqueTypes) {
      final rows = local[type] = await repository.read(type);
      final latest = rows.lastOrNull?.date;
      needsSync[type] = [
        for (final date in requested)
          !date.isAfter(today) &&
              !date.isBefore(type.historyStart) &&
              (latest == null || latest.isBefore(date)),
      ];
      if (needsSync[type]!.contains(true)) {
        starts[type] = latest ?? type.historyStart;
        for (var i = 0; i < requested.length; i++) {
          if (needsSync[type]![i] &&
              (through == null || requested[i].isAfter(through))) {
            through = requested[i];
          }
        }
      }
    }
    final failures = through == null
        ? <InterestRateType, ReferenceRateMissingReason?>{}
        : await _synchronize(starts, through);
    for (final type in starts.keys) {
      local[type] = await repository.read(type);
    }
    return Map.unmodifiable({
      for (final type in uniqueTypes)
        type: List<ReferenceRateResolution>.unmodifiable([
          for (var i = 0; i < requested.length; i++)
            if (requested[i].isAfter(today))
              ReferenceRateResolution(
                date: requested[i],
                reason: ReferenceRateMissingReason.futureDate,
              )
            else if (needsSync[type]![i] && failures[type] != null)
              ReferenceRateResolution(
                date: requested[i],
                reason: failures[type],
              )
            else
              _resolveLocal(local[type]!, requested[i]),
        ]),
    });
  }

  ReferenceRateResolution _resolveLocal(
    List<ReferenceRate> rates,
    DateTime date,
  ) {
    final rate = rates.where((r) => !r.date.isAfter(date)).lastOrNull;
    return ReferenceRateResolution(
      date: date,
      rate: rate,
      reason: rate == null ? ReferenceRateMissingReason.noHistory : null,
    );
  }

  Future<Map<InterestRateType, ReferenceRateMissingReason?>> _synchronize(
    Map<InterestRateType, DateTime> starts,
    DateTime through,
  ) async {
    final remaining = Map<InterestRateType, DateTime>.of(starts);
    final pending =
        <Future<Map<InterestRateType, ReferenceRateMissingReason?>>>[];
    for (final active in _synchronizations) {
      if (active.through.isBefore(through)) continue;
      final covered = remaining.keys
          .where(
            (type) =>
                active.starts[type] != null &&
                !active.starts[type]!.isAfter(remaining[type]!),
          )
          .toList();
      if (covered.isEmpty) continue;
      for (final type in covered) {
        remaining.remove(type);
      }
      pending.add(
        active.result.then(
          (result) => {for (final type in covered) type: result[type]},
        ),
      );
    }
    if (remaining.isNotEmpty) {
      final active = _Synchronization(remaining, through);
      _synchronizations.add(active);
      active.result = _fetchAndMerge(remaining, through).whenComplete(() {
        _synchronizations.remove(active);
      });
      pending.add(active.result);
    }
    return {for (final result in await Future.wait(pending)) ...result};
  }

  Future<Map<InterestRateType, ReferenceRateMissingReason?>> _fetchAndMerge(
    Map<InterestRateType, DateTime> starts,
    DateTime through,
  ) async {
    final known = <BenchmarkSeries, Map<DateTime, int>>{};
    for (final type in starts.keys) {
      known[_series(type)] = {
        for (final r in await repository.read(type)) r.date: r.ratePpm,
      };
    }
    final remote = await benchmarks.benchmarkRateHistory(
      {for (final e in starts.entries) _series(e.key): e.value},
      through,
      known,
    );
    final result = <InterestRateType, ReferenceRateMissingReason?>{};
    for (final type in starts.keys) {
      final data = remote[_series(type)]!;
      result[type] = switch (data.issue) {
        BenchmarkIssue.conflict => ReferenceRateMissingReason.dataConflict,
        BenchmarkIssue.noHistory => ReferenceRateMissingReason.noHistory,
        BenchmarkIssue.unavailable =>
          ReferenceRateMissingReason.sourceUnavailable,
        null => null,
      };
      if (data.issue != null) continue;
      try {
        await runner.run(
          () => repository.merge(type, [
            for (final r in data.rows)
              ReferenceRate(
                type: type,
                date: r.date,
                ratePpm: r.ratePpm,
                source: r.source.code,
              ),
          ]),
        );
      } on AppException catch (e) {
        if (e.code != ReferenceRateErrorCode.conflict.code) rethrow;
        result[type] = ReferenceRateMissingReason.dataConflict;
      }
    }
    return result;
  }
}

BenchmarkSeries _series(InterestRateType type) => switch (type) {
  InterestRateType.lprOneYear => BenchmarkSeries.lpr1y,
  InterestRateType.lprFiveYearPlus => BenchmarkSeries.lpr5y,
  InterestRateType.loanBenchmarkShortTerm => BenchmarkSeries.shortLoan,
  InterestRateType.loanBenchmarkLongTerm => BenchmarkSeries.longLoan,
  InterestRateType.fixed => throw ArgumentError('固定利率没有公共报价'),
};

class _Synchronization {
  _Synchronization(this.starts, this.through);
  final Map<InterestRateType, DateTime> starts;
  final DateTime through;
  late final Future<Map<InterestRateType, ReferenceRateMissingReason?>> result;
}
