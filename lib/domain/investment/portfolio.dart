import 'package:decimal/decimal.dart';

enum InvestmentKind {
  opening('期初持仓'),
  buy('买入'),
  sell('卖出'),
  dividend('现金分红'),
  rights('配股认购'),
  bonus('送转股'),
  holdingFee('记录税费'),
  interest('投资利息');

  const InvestmentKind(this.label);
  final String label;
  bool get usesTradeTerms =>
      this == opening || this == buy || this == sell || this == rights;
  bool get usesQuantity => usesTradeTerms || this == bonus;
  bool get stockOnly => this == rights || this == bonus;
}

enum InvestmentVenue {
  mainland('沪深股票'),
  hongKong('港股'),
  usa('美股'),
  exchange('场内基金'),
  fund('场外基金');

  const InvestmentVenue(this.label);
  final String label;

  bool get isFund => this == exchange || this == fund;
  String get quantityLabel => isFund ? '份额' : '股数';
  String get quantityUnit => isFund ? '份' : '股';

  String operationLabel(InvestmentKind kind) => switch (kind) {
    InvestmentKind.buy when this == fund => '申购',
    InvestmentKind.sell when this == fund => '赎回',
    _ => kind.label,
  };
}

typedef HoldingKey = ({String product, InvestmentVenue venue});
typedef Holding = ({int quantity, int cost});

extension HoldingCost on Holding {
  Decimal? get unitCost => quantity == 0
      ? null
      : (Decimal.fromInt(cost).shift(4) / Decimal.fromInt(quantity)).toDecimal(
          scaleOnInfinitePrecision: 8,
          toBigInt: (value) => value.round(),
        );
}

typedef InvestmentProduct = ({
  String id,
  String name,
  String code,
  String market,
});
typedef InvestmentEvent = ({
  String id,
  String book,
  String product,
  InvestmentVenue venue,
  InvestmentKind kind,
  DateTime time,
  int quantity,
  int amount,
  int fee,
  String? note,
});
typedef InvestmentImpact = ({
  int opening,
  int gain,
  int dividend,
  int interest,
  int fee,
});

int investmentQuantity(String value) {
  final d = Decimal.parse(value.trim()).shift(6);
  if (!d.isInteger || d <= Decimal.zero || !d.toBigInt().isValidInt) {
    throw const FormatException('数量必须大于零，最多六位小数');
  }
  return d.toBigInt().toInt();
}

String formatQuantity(int micros) =>
    Decimal.fromInt(micros).shift(-6).toString();

typedef InvestmentResult = ({Holding after, int saleBasis});
typedef RecordedActivity = ({InvestmentEvent event, InvestmentResult result});

int compareInvestmentEvents(InvestmentEvent a, InvestmentEvent b) {
  // Activity timestamps are persisted in seconds; use the same order before and after a reload.
  final time = (a.time.millisecondsSinceEpoch ~/ 1000).compareTo(
    b.time.millisecondsSinceEpoch ~/ 1000,
  );
  return time != 0 ? time : a.id.compareTo(b.id);
}

InvestmentImpact investmentImpact(InvestmentEvent e, int saleBasis) => (
  opening: e.kind == InvestmentKind.opening ? e.amount : 0,
  gain: e.kind == InvestmentKind.sell ? e.amount - saleBasis : 0,
  dividend: e.kind == InvestmentKind.dividend ? e.amount : 0,
  interest: e.kind == InvestmentKind.interest ? e.amount : 0,
  fee: e.fee,
);

/// Null means no opening or quantity-changing activity has preceded this one.
InvestmentResult applyInvestment(Holding? previous, InvestmentEvent e) {
  final k = e.kind;
  if (k.stockOnly && e.venue.isFund) throw const FormatException('该操作仅适用于股票');
  final validQuantity = switch (k) {
    InvestmentKind.opening => e.quantity >= 0,
    _ when k.usesQuantity => e.quantity > 0,
    _ => e.quantity == 0,
  };
  if (e.fee < 0 ||
      e.amount < 0 ||
      !validQuantity ||
      switch (k) {
        InvestmentKind.opening =>
          previous != null || e.fee != 0 || (e.quantity == 0 && e.amount != 0),
        InvestmentKind.bonus => e.amount != 0 || e.fee != 0,
        InvestmentKind.holdingFee => e.amount != 0 || e.fee == 0,
        _ => e.amount == 0,
      }) {
    throw FormatException(
      k == InvestmentKind.opening && previous != null
          ? '期初持仓须早于该持仓的买卖且只能录入一次'
          : '请检查数量、成交金额和费用',
    );
  }
  final h = previous ?? (quantity: 0, cost: 0);
  if (k == InvestmentKind.sell) {
    if (e.quantity > h.quantity) {
      throw FormatException(
        '${e.time.toLocal()} 的${e.venue.operationLabel(k)}（${e.id}）数量超过当时持有的${e.venue.quantityLabel}',
      );
    }
    final q = BigInt.from(h.quantity);
    final basis =
        ((BigInt.from(h.cost) * BigInt.from(e.quantity) + q ~/ BigInt.two) ~/ q)
            .toInt();
    return (
      after: (quantity: h.quantity - e.quantity, cost: h.cost - basis),
      saleBasis: basis,
    );
  }
  if (k.usesQuantity) {
    return (
      after: (quantity: h.quantity + e.quantity, cost: h.cost + e.amount),
      saleBasis: 0,
    );
  }
  return (after: h, saleBasis: 0);
}

class InvestmentPortfolio {
  InvestmentPortfolio(
    Map<HoldingKey, Holding> holdings,
    Set<HoldingKey> emptyOpenings,
  ) : holdings = Map.unmodifiable(holdings),
      emptyOpenings = Set.unmodifiable(emptyOpenings);
  final Map<HoldingKey, Holding> holdings;
  final Set<HoldingKey> emptyOpenings;
  bool isCurrent(HoldingKey key) =>
      (holdings[key]?.quantity ?? 0) > 0 || emptyOpenings.contains(key);
  int get cost => holdings.values.fold(0, (a, b) => a + b.cost);
  factory InvestmentPortfolio.replay(Iterable<InvestmentEvent> events) {
    final holdings = <HoldingKey, Holding>{};
    final started = <HoldingKey>{};
    final emptyOpenings = <HoldingKey>{};
    for (final e in events.toList()..sort(compareInvestmentEvents)) {
      final key = (product: e.product, venue: e.venue);
      final result = applyInvestment(
        started.contains(key) ? holdings[key] : null,
        e,
      );
      holdings[key] = result.after;
      if (e.kind.usesQuantity) started.add(key);
      if (e.kind == InvestmentKind.opening && e.quantity == 0) {
        emptyOpenings.add(key);
      } else if (e.quantity > 0) {
        emptyOpenings.remove(key);
      }
    }
    return InvestmentPortfolio(holdings, emptyOpenings);
  }
}
