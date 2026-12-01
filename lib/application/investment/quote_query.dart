import 'dart:async';
import 'dart:math' as math;
import 'package:decimal/decimal.dart';
import 'package:logging/logging.dart';
import 'market_data.dart';
import 'quote_window.dart';
export 'market_data.dart';
export 'quote_window.dart' show quoteDay;

enum QuoteBasis {
  latest('最新价'),
  close('收盘价'),
  nav('单位净值');

  const QuoteBasis(this.label);
  final String label;
}

typedef InvestmentQuote = ({
  Decimal price,
  DateTime time,
  String source,
  QuoteBasis basis,
});
typedef QuoteResult = ({
  QuoteInstrument instrument,
  InvestmentQuote? quote,
  bool failed,
});
typedef _Key = ({QuoteInstrument instrument, QuoteBasis basis});

class _Entry {
  _Entry(this.used);
  DateTime used;
  InvestmentQuote? quote;
  DateTime? checked, manual;
  bool failed = false;

  bool reusable(QuoteBasis basis, QuoteWindow window, DateTime at) {
    if (checked == null) return false;
    final elapsed = at.difference(checked!);
    if (failed) return elapsed < const Duration(minutes: 1);
    final q = quote;
    if (q == null) return false;
    final prev = QuoteWindow(checked!);
    if (basis == QuoteBasis.latest) {
      return quoteDay(q.time) == window.day &&
          (elapsed < const Duration(minutes: 1) && prev.lunch == window.lunch ||
              prev.lunch && window.lunch);
    }
    final target = basis == QuoteBasis.close
        ? window.closeThrough
        : window.navCheckDay;
    return !q.time.isBefore(target) ||
        elapsed < const Duration(minutes: 30) &&
            (basis == QuoteBasis.close
                    ? prev.closeThrough
                    : prev.navCheckDay) ==
                target;
  }
}

class SourceLimiter {
  SourceLimiter(this.now, this.spacing);
  final DateTime Function() now;
  final Duration spacing;
  final _queue = <String, Future<void>>{};
  final _next = <String, DateTime>{}, _cooldown = <String, DateTime>{};
  final _strikes = <String, int>{};
  Future<T> run<T>(String group, Future<T> Function() action) {
    final result = (_queue[group] ?? Future<void>.value()).then((_) async {
      final remaining = _cooldown[group]?.difference(now());
      if (remaining != null && remaining > Duration.zero) {
        throw QuoteThrottled(remaining);
      }
      final wait = _next[group]?.difference(now());
      if (wait != null && wait > Duration.zero) {
        await Future<void>.delayed(wait);
      }
      _next[group] = now().add(spacing);
      try {
        final value = await action();
        _strikes.remove(group);
        return value;
      } on QuoteThrottled catch (e) {
        final n = math.min(3, _strikes[group] ?? 0);
        _strikes[group] = n + 1;
        _cooldown[group] = now().add(e.delay ?? Duration(minutes: 5 << n));
        rethrow;
      }
    });
    _queue[group] = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }
}

class QuoteQuery {
  QuoteQuery(
    this.sources, {
    DateTime Function()? now,
    this.capacity = 512,
    Duration spacing = const Duration(seconds: 1),
    SourceLimiter? limiter,
  }) : now = now ?? DateTime.now,
       limiter = limiter ?? SourceLimiter(now ?? DateTime.now, spacing),
       assert(capacity > 0);
  final List<MarketSource> sources;
  final DateTime Function() now;
  final int capacity;
  final SourceLimiter limiter;
  final _cache = <_Key, _Entry>{};
  final _pending = <_Key, Future<bool>>{};
  final _trades = <TradeSource, Map<QuoteInstrument, Completer<LastTrade?>>>{};

  _Entry? _read(_Key key, DateTime at) {
    final entry = _cache.remove(key);
    if (entry == null ||
        at.difference(entry.used) >= const Duration(hours: 24)) {
      return null;
    }
    entry.used = at;
    return _cache[key] = entry;
  }

  void _store(_Key key, _Entry e) {
    _cache.remove(key);
    _cache[key] = e;
    while (_cache.length > capacity) {
      _cache.remove(_cache.keys.first);
    }
  }

  InvestmentQuote? cached(QuoteInstrument i) {
    final at = now();
    InvestmentQuote? read(QuoteBasis b) =>
        _read((instrument: i, basis: b), at)?.quote;
    if (i.market == 'fund') return read(QuoteBasis.nav);
    final trade = read(QuoteBasis.latest), close = read(QuoteBasis.close);
    if (trade == null || close == null) return trade ?? close;
    return quoteDay(trade.time) == quoteDay(at) &&
            close.time.isBefore(quoteDay(trade.time))
        ? trade
        : close;
  }

  Stream<QuoteResult> getQuotes(
    Iterable<QuoteInstrument> instruments, {
    bool forceRefresh = false,
  }) =>
      Stream.fromFutures(instruments.toSet().map((i) => _get(i, forceRefresh)));
  Future<QuoteResult> _get(QuoteInstrument i, bool force) async {
    final at = now(), window = QuoteWindow(at);
    final basis = i.market == 'fund'
        ? QuoteBasis.nav
        : window.tryTrades
        ? QuoteBasis.latest
        : QuoteBasis.close;
    final ok = await _ensure((instrument: i, basis: basis), at, window, force);
    if (!ok && basis == QuoteBasis.latest) {
      await _ensure(
        (instrument: i, basis: QuoteBasis.close),
        at,
        window,
        force,
      );
    }
    return (instrument: i, quote: cached(i), failed: !ok);
  }

  Future<bool> _ensure(_Key key, DateTime at, QuoteWindow window, bool force) {
    final e = _read(key, at) ?? _Entry(at);
    final inFlight = _pending[key];
    if (inFlight != null) {
      if (force) e.manual = at;
      return inFlight;
    }
    if (force
        ? e.manual != null &&
              at.difference(e.manual!) < const Duration(seconds: 10)
        : e.reusable(key.basis, window, at)) {
      return Future.value(!e.failed);
    }
    if (force) e.manual = at;
    _store(key, e);
    return _pending[key] = _fetch(key, window, e.quote)
        .then((q) {
          e.checked = now();
          e.used = e.checked!;
          e.failed = q == null;
          if (q != null) e.quote = q;
          _store(key, e);
          return !e.failed;
        })
        .whenComplete(() {
          _pending.remove(key);
        });
  }

  // Coalesce simultaneous callers before submitting provider-sized batches.
  Future<LastTrade?> _trade(TradeSource source, QuoteInstrument i) {
    final batch = _trades.putIfAbsent(source, () => {});
    if (batch.isEmpty) {
      scheduleMicrotask(() {
        _trades.remove(source);
        final keys = batch.keys.toList();
        for (var start = 0; start < keys.length; start += source.batchSize) {
          final chunk = keys.sublist(
            start,
            math.min(start + source.batchSize, keys.length),
          );
          limiter
              .run(source.limitGroup, () => source.latestTrades(chunk))
              .then(
                (rows) {
                  for (final k in chunk) {
                    batch[k]!.complete(rows[k]);
                  }
                },
                onError: (Object e, StackTrace st) {
                  for (final k in chunk) {
                    batch[k]!.completeError(e, st);
                  }
                },
              );
        }
      });
    }
    return batch.putIfAbsent(i, Completer<LastTrade?>.new).future;
  }

  Future<InvestmentQuote?> _fetch(
    _Key key,
    QuoteWindow window,
    InvestmentQuote? previous,
  ) async {
    final basis = key.basis, i = key.instrument;
    final end = basis == QuoteBasis.nav ? window.day : window.closeThrough;
    final range = (start: end.subtract(const Duration(days: 365)), end: end);
    InvestmentQuote? best;
    for (final s in sources) {
      try {
        if (basis == QuoteBasis.latest && s is TradeSource) {
          final row = await _trade(s, i);
          if (row == null ||
              row.price <= Decimal.zero ||
              quoteDay(row.tradedAt) != window.day ||
              row.tradedAt.isAfter(now().add(const Duration(minutes: 5))) ||
              (previous != null && row.tradedAt.isBefore(previous.time))) {
            continue;
          }
          return (
            price: row.price,
            time: row.tradedAt,
            source: s.name,
            basis: basis,
          );
        }
        final List<DailyPrice> rows;
        if (basis == QuoteBasis.close && s is CloseSource) {
          rows = await limiter.run(s.limitGroup, () => s.dailyCloses(i, range));
        } else if (basis == QuoteBasis.nav && s is NavSource) {
          rows = await limiter.run(
            s.limitGroup,
            () => s.unitNavs(i.code, range),
          );
        } else {
          continue;
        }
        for (final row in rows) {
          if (row.price <= Decimal.zero ||
              row.day.isAfter(end) ||
              row.day.isBefore(range.start) ||
              previous != null && row.day.isBefore(previous.time)) {
            continue;
          }
          if (best == null || best.time.isBefore(row.day)) {
            best = (
              price: row.price,
              time: row.day,
              basis: basis,
              source: s.name,
            );
          }
        }
        if (best != null && (basis == QuoteBasis.nav || best.time == end)) {
          break;
        }
      } on FormatException {
        Logger(
          'application.investment.quotes',
        ).warning('quote.invalid_response: ${s.limitGroup}/${basis.name}');
      } on Exception {
        // A provider failure is isolated to this attempt; retain earlier data.
        continue;
      }
    }
    return best;
  }
}
