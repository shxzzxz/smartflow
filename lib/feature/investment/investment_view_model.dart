import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../app/investment_providers.dart';
import '../../application/investment/investment_service.dart';
import '../../application/investment/holding_valuation.dart';
import '../../core/money/money.dart';
import '../shared/provider/book_providers.dart';
import 'investment_amounts.dart';
export '../../application/investment/investment_service.dart';
export '../../app/investment_providers.dart' show investmentAccountProvider;
export '../../application/investment/holding_valuation.dart'
    show HoldingReturns, PricedHolding, priceHolding;
export '../../application/investment/quote_query.dart'
    show QuoteBasis, InvestmentQuote;

final investmentActionsProvider = Provider((ref) => InvestmentActions(ref));

Set<HoldingKey> historicalHoldingKeys(InvestmentAccountData data) => {
  for (final key in data.portfolio.holdings.keys)
    if (!data.portfolio.isCurrent(key)) key,
};
typedef ValuationScope = ({String account, HoldingKey? holding});
typedef PricingState = ({
  HoldingValuation? value,
  bool refreshing,
  bool failed,
});
final pricingProvider = NotifierProvider.autoDispose
    .family<PricingModel, PricingState, ValuationScope>(PricingModel.new);

class PricingModel extends Notifier<PricingState> {
  PricingModel(this.scope);
  final ValuationScope scope;
  @override
  PricingState build() {
    var started = false;
    final query = ref.watch(investmentValuationsProvider);
    ref.listen(investmentAccountProvider(scope.account), (_, next) {
      final data = next.asData?.value;
      if (data == null) return;
      if (!started) {
        started = true;
        scheduleMicrotask(() {
          if (ref.mounted) _load(false);
        });
      } else {
        state = (
          value: query.snapshot(data, scope.holding),
          refreshing: state.refreshing,
          failed: state.failed,
        );
      }
    }, fireImmediately: true);
    return (value: null, refreshing: false, failed: false);
  }

  Future<void> refresh() => _load(true);
  void revalue() {
    final d = ref.read(investmentAccountProvider(scope.account)).asData?.value;
    if (d != null) {
      state = (
        value: ref
            .read(investmentValuationsProvider)
            .snapshot(d, scope.holding),
        refreshing: state.refreshing,
        failed: state.failed,
      );
    }
  }

  Future<void> _load(bool force) async {
    if (state.refreshing) return;
    final query = ref.read(investmentValuationsProvider), key = scope.holding;
    final initial = ref
        .read(investmentAccountProvider(scope.account))
        .asData
        ?.value;
    state = (value: state.value, refreshing: true, failed: false);
    try {
      final stream = key == null
          ? query.getAccountValuation(scope.account, forceRefresh: force)
          : query.getHoldingValuation(scope.account, key, forceRefresh: force);
      await for (final result in stream) {
        if (!ref.mounted) return;
        final latest = ref
            .read(investmentAccountProvider(scope.account))
            .asData
            ?.value;
        state = (
          value: latest != null && !identical(initial, latest)
              ? query.snapshot(latest, key)
              : result.valuation,
          refreshing: true,
          failed: result.failed,
        );
      }
    } on Exception {
      if (ref.mounted) {
        state = (value: state.value, refreshing: true, failed: true);
      }
    } finally {
      if (ref.mounted) {
        state = (value: state.value, refreshing: false, failed: state.failed);
      }
    }
  }
}

final holdingActivitiesProvider = StreamProvider.autoDispose
    .family<List<InvestmentEvent>, ({String account, HoldingKey holding})>(
      (ref, scope) => ref
          .watch(investmentServiceProvider)
          .watchHoldingActivities(scope.account, scope.holding),
    );

class InvestmentActions {
  InvestmentActions(this.ref);
  Future<String?> lookupProductName(InvestmentVenue venue, String code) =>
      ref.read(productNamesProvider).lookupProductName(venue, code);
  final Ref ref;

  Future<void> remove(String id, InvestmentEvent e) =>
      ref.read(investmentServiceProvider).remove(id, e);
  Future<void> editProduct(
    String account,
    InvestmentProduct old,
    String name,
    String code,
  ) {
    final market = old.market == 'sh' || old.market == 'sz'
        ? (RegExp(r'^[69]').hasMatch(code.trim()) ? 'sh' : 'sz')
        : old.market;
    return ref
        .read(investmentServiceProvider)
        .editProduct(account, old, name: name, code: code, market: market);
  }

  InvestmentProduct resolveProduct(
    InvestmentAccountData data, {
    required InvestmentVenue venue,
    required String code,
    required String name,
  }) {
    code = code.trim().toUpperCase();
    name = name.trim();
    if (code.isEmpty) throw const FormatException('请填写产品代码');
    if (name.isEmpty) throw const FormatException('请填写产品名称');
    final market = switch (venue) {
      InvestmentVenue.exchange || InvestmentVenue.fund => 'fund',
      InvestmentVenue.mainland => RegExp(r'^[69]').hasMatch(code) ? 'sh' : 'sz',
      InvestmentVenue.usa => 'us',
      InvestmentVenue.hongKong => 'hk',
    };
    final same = data.products.values
        .where((p) => p.market == market && p.code == code)
        .firstOrNull;
    return same ??
        (id: const Uuid().v7(), name: name, code: code, market: market);
  }

  Future<void> save(
    String account,
    InvestmentProduct product, {
    required InvestmentVenue venue,
    required InvestmentKind kind,
    required String quantity,
    required String amount,
    required String fee,
    required DateTime time,
    required String unitPrice,
    String note = '',
    InvestmentEvent? previous,
  }) async {
    final terms = kind.usesTradeTerms
        ? resolveInvestmentAmounts(
            quantity: quantity,
            total: amount,
            unitPrice: unitPrice,
            opening: kind == InvestmentKind.opening,
          )
        : null;
    final money =
        kind == InvestmentKind.bonus || kind == InvestmentKind.holdingFee
        ? Money.zero()
        : terms?.total ?? Money.tryParse(amount);
    final charge = Money.tryParse(fee.trim().isEmpty ? '0' : fee);
    if (kind == InvestmentKind.holdingFee &&
        (charge == null || charge.minorUnits <= 0)) {
      throw const FormatException('扣款金额必须大于零');
    }
    if (money == null || charge == null) {
      throw const FormatException('请输入有效的成交金额和费用');
    }
    final book =
        previous?.book ??
        (await ref.read(bookSelectionViewModelProvider.notifier).snapshot())
            .currentBook
            .id;
    await ref.read(investmentServiceProvider).save(account, product, (
      id: previous?.id ?? const Uuid().v7(),
      book: book,
      product: product.id,
      venue: venue,
      kind: kind,
      time: time,
      quantity: kind == InvestmentKind.bonus
          ? investmentQuantity(quantity)
          : terms?.quantity ?? 0,
      amount: money.minorUnits,
      fee: kind == InvestmentKind.opening ? 0 : charge.minorUnits,
      note: kind == InvestmentKind.holdingFee && note.trim().isNotEmpty
          ? note.trim()
          : null,
    ), previous: previous);
  }
}
