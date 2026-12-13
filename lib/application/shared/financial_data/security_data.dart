import '../../../domain/shared/financial_data/security_exchange.dart';
import 'observation.dart';

export '../../../domain/shared/financial_data/security_exchange.dart';
export 'observation.dart';

sealed class SecurityRef {
  const SecurityRef(this.code);
  final String code;
  SecurityExchange? get exchange;
  String get cacheKey;

  @override
  bool operator ==(Object other) =>
      other is SecurityRef &&
      runtimeType == other.runtimeType &&
      code == other.code &&
      exchange == other.exchange;
  @override
  int get hashCode => Object.hash(runtimeType, code, exchange);
}

final class StockRef extends SecurityRef {
  const StockRef({required String code, required this.exchange}) : super(code);
  @override
  final SecurityExchange exchange;
  @override
  String get cacheKey => 'stock:$code:${exchange.code}';
}

sealed class FundRef extends SecurityRef {
  const FundRef(super.code);
}

final class ExchangeFundRef extends FundRef {
  const ExchangeFundRef({required String code, required this.exchange})
    : super(code);
  @override
  final SecurityExchange exchange;
  @override
  String get cacheKey => 'fund:$code:${exchange.code}';
}

final class OffExchangeFundRef extends FundRef {
  const OffExchangeFundRef({required String code}) : super(code);
  @override
  SecurityExchange? get exchange => null;
  @override
  String get cacheKey => 'fund:$code:off_exchange';
}

class StockInfo {
  const StockInfo({
    required this.ref,
    required this.name,
    this.industry,
    this.listedOn,
  });
  final StockRef ref;
  final String name;
  final String? industry, listedOn;
}

class AnnualFeeDescriptions {
  const AnnualFeeDescriptions({
    this.management,
    this.custody,
    this.salesService,
  });
  final String? management, custody, salesService;
}

class FundInfo {
  const FundInfo({
    required this.ref,
    required this.name,
    this.fullName,
    this.fundType,
    this.manager,
    this.custodian,
    this.establishedOn,
    this.benchmark,
    this.annualFeeDescriptions,
  });
  final FundRef ref;
  final String name;
  final String? fullName,
      fundType,
      manager,
      custodian,
      establishedOn,
      benchmark;
  final AnnualFeeDescriptions? annualFeeDescriptions;
}

enum QuoteTimeKind { snapshot, trade }

typedef QuoteTime = ({DateTime at, QuoteTimeKind kind});

enum VolumeUnit { share, fundUnit, lot, sourceUnit }

typedef QuoteVolume = ({String value, VolumeUnit unit});

class SecurityQuote<R extends SecurityRef> {
  const SecurityQuote({
    required this.ref,
    this.lastPrice,
    this.previousClose,
    this.currency,
    this.time,
    this.open,
    this.high,
    this.low,
    this.volume,
    this.turnover,
  });
  final R ref;
  final String? lastPrice, previousClose, currency, open, high, low, turnover;
  final QuoteTime? time;
  final QuoteVolume? volume;
}

class OffExchangeFundNav {
  const OffExchangeFundNav({
    required this.ref,
    required this.navDate,
    required this.unitNav,
    this.currency,
    this.accumulatedNav,
    this.dailyReturnPct,
  });
  final OffExchangeFundRef ref;
  final String navDate, unitNav;
  final String? currency, accumulatedNav, dailyReturnPct;
}

/// Source methods return only facts supplied by that source. Exceptions are
/// translated at the query boundary; unsupported capabilities remain explicit.
abstract class SecurityDataSource {
  DataProvider get provider;
  Future<Observation<StockInfo>> getStockInfo(StockRef ref) async =>
      const Observation.unsupported();
  Future<Observation<FundInfo>> getFundInfo(FundRef ref) async =>
      const Observation.unsupported();
  Future<Observation<SecurityQuote<StockRef>>> getStockQuote(
    StockRef ref,
  ) async => const Observation.unsupported();
  Future<Observation<SecurityQuote<ExchangeFundRef>>> getExchangeFundQuote(
    ExchangeFundRef ref,
  ) async => const Observation.unsupported();
  Future<Observation<OffExchangeFundNav>> getLatestOffExchangeFundNav(
    OffExchangeFundRef ref,
  ) async => const Observation.unsupported();
}

abstract interface class SecurityData {
  Future<Observation<StockInfo>> getStockInfo(
    StockRef ref, {
    DataProvider? source,
  });
  Future<Observation<FundInfo>> getFundInfo(
    FundRef ref, {
    DataProvider? source,
  });
  Future<Observation<SecurityQuote<StockRef>>> getStockQuote(
    StockRef ref, {
    DataProvider? source,
  });
  Future<Observation<SecurityQuote<ExchangeFundRef>>> getExchangeFundQuote(
    ExchangeFundRef ref, {
    DataProvider? source,
  });
  Future<Observation<OffExchangeFundNav>> getLatestOffExchangeFundNav(
    OffExchangeFundRef ref, {
    DataProvider? source,
  });
}
