import '../../../core/money/booking_rates.dart';
import '../../../core/money/money.dart';
import '../valobj/holding_key.dart';
import '../valobj/investment_enum.dart';
import '../valobj/investment_settlement.dart';
import '../../../core/error/app_exception.dart';
import '../valobj/investment_error_code.dart';

class InvestmentActivity {
  const InvestmentActivity({
    required this.id,
    required this.key,
    required this.bookId,
    required this.kind,
    required this.occurredAt,
    required this.quantity,
    required this.amount,
    required this.fee,
    required this.rates,
    this.note,
    this.settlement,
    this.version = 0,
    this.carriedCost = 0,
  });
  final String id;
  final HoldingKey key;
  final String bookId;
  final InvestmentActivityKind kind;
  final DateTime occurredAt;

  /// Millionths of one share/unit.
  final int quantity;
  final Money amount;
  final Money fee;
  final BookingRates rates;
  final String? note;
  final InvestmentSettlement? settlement;
  final int version;
  final int carriedCost;

  void ensureHoldingIdentity(InvestmentActivity? previous) {
    if (previous != null && previous.key != key) {
      throw BusinessException(InvestmentErrorCode.conflict);
    }
  }

  InvestmentActivity atRecordedTime() => InvestmentActivity(
    id: id,
    key: key,
    bookId: bookId,
    kind: kind,
    occurredAt: DateTime.fromMillisecondsSinceEpoch(
      occurredAt.millisecondsSinceEpoch ~/ 1000 * 1000,
      isUtc: true,
    ),
    quantity: quantity,
    amount: amount,
    fee: fee,
    rates: rates,
    note: note,
    settlement: settlement,
    version: version,
    carriedCost: carriedCost,
  );

  bool sameFacts(InvestmentActivity other) =>
      id == other.id &&
      key == other.key &&
      bookId == other.bookId &&
      kind == other.kind &&
      occurredAt.isAtSameMomentAs(other.occurredAt) &&
      quantity == other.quantity &&
      amount == other.amount &&
      fee == other.fee &&
      note == other.note &&
      _sameRates(rates, other.rates) &&
      _sameSettlement(settlement, other.settlement);

  void ensureRevisionOf(InvestmentActivity? old) {
    if (old == null ||
        old.key != key ||
        old.kind != kind ||
        old.bookId != bookId) {
      throw BusinessException(InvestmentErrorCode.conflict);
    }
  }

  void ensureDeletable() {
    if (kind == InvestmentActivityKind.opening) {
      invalidInvestment('期初记录不可删除，请更正期初数量与成本。');
    }
  }

  InvestmentActivity withResult({required int carriedCost, int? version}) =>
      InvestmentActivity(
        id: id,
        key: key,
        bookId: bookId,
        kind: kind,
        occurredAt: occurredAt,
        quantity: quantity,
        amount: amount,
        fee: fee,
        rates: rates,
        note: note,
        settlement: settlement,
        version: version ?? this.version,
        carriedCost: carriedCost,
      );
}

bool _sameRates(BookingRates a, BookingRates b) =>
    a.baseCurrency == b.baseCurrency &&
    a.rates.length == b.rates.length &&
    a.rates.entries.every((entry) => b.rates[entry.key] == entry.value);

bool _sameSettlement(InvestmentSettlement? a, InvestmentSettlement? b) =>
    a == null || b == null
    ? a == b
    : a.accountId == b.accountId &&
          a.externalAmount == b.externalAmount &&
          a.platformAmount == b.platformAmount &&
          _sameRates(a.rates, b.rates);
