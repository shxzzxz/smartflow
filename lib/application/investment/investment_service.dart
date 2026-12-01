import '../../domain/investment/portfolio.dart';
import '../shared/transaction_runner.dart';
export '../../domain/investment/portfolio.dart';

typedef InvestmentAccountData = ({
  String name,
  bool archived,
  int balance,
  Map<String, InvestmentProduct> products,
  InvestmentPortfolio portfolio,
});

abstract interface class InvestmentService {
  Stream<InvestmentAccountData> watch(String account);
  Stream<List<InvestmentEvent>> watchHoldingActivities(
    String account,
    HoldingKey key,
  );
  Future<void> save(
    String account,
    InvestmentProduct product,
    InvestmentEvent event, {
    InvestmentEvent? previous,
  });
  Future<void> remove(String account, InvestmentEvent previous);
  Future<void> editProduct(
    String account,
    InvestmentProduct previous, {
    required String name,
    required String code,
    required String market,
  });
}

abstract interface class InvestmentStore {
  Stream<InvestmentAccountData> watch(String account);
  Stream<List<InvestmentEvent>> watchHoldingActivities(
    String account,
    HoldingKey key,
  );
  Future<InvestmentAccountData> load(String account);
  Future<RecordedActivity?> findActivity(String account, String id);
  Future<Holding?> precedingHolding(String account, InvestmentEvent start);
  Future<List<RecordedActivity>> activitiesFrom(
    String account,
    InvestmentEvent start,
  );
  Future<void> writeResult(String id, InvestmentResult result);
  Future<void> write(
    String account,
    String id,
    InvestmentEvent? event,
    InvestmentProduct? product,
  );
  Future<void> replacePosting(
    String account,
    String activityId,
    InvestmentEvent? event,
    InvestmentImpact? impact, {
    bool keepFee = false,
  });
  Future<int> balance(String account);
  Future<void> putProduct(InvestmentProduct product);
}

class PortfolioService implements InvestmentService {
  const PortfolioService(this.store, this.runner);
  final InvestmentStore store;
  final TransactionRunner runner;
  @override
  Stream<List<InvestmentEvent>> watchHoldingActivities(
    String account,
    HoldingKey key,
  ) => store.watchHoldingActivities(account, key);
  @override
  Future<void> editProduct(
    String account,
    InvestmentProduct previous, {
    required String name,
    required String code,
    required String market,
  }) => runner.run(() async {
    final data = await store.load(account);
    if (data.archived || data.products[previous.id] != previous) {
      throw const FormatException('产品资料已变化，请重新打开');
    }
    name = name.trim();
    code = code.trim().toUpperCase();
    if (code.isEmpty) throw const FormatException('请填写产品代码');
    if (name.isEmpty) throw const FormatException('请填写产品名称');
    if (data.products.values.any(
      (p) => p.id != previous.id && p.market == market && p.code == code,
    )) {
      throw const FormatException('该市场已存在相同产品');
    }
    await store.putProduct((
      id: previous.id,
      name: name,
      code: code,
      market: market,
    ));
  });
  @override
  Stream<InvestmentAccountData> watch(String account) => store.watch(account);
  @override
  Future<void> save(
    String account,
    InvestmentProduct product,
    InvestmentEvent event, {
    InvestmentEvent? previous,
  }) => _change(account, event.id, previous, event, product);
  @override
  Future<void> remove(String account, InvestmentEvent previous) =>
      _change(account, previous.id, previous, null, null);
  Future<void> _change(
    String account,
    String id,
    InvestmentEvent? expected,
    InvestmentEvent? next,
    InvestmentProduct? product,
  ) => runner.run(() async {
    final data = await store.load(account);
    if (data.archived) throw const FormatException('投资账户已归档');
    final original = await store.findActivity(account, id);
    if (original?.event != expected) throw const FormatException('活动已变化，请重新打开');
    if (next?.kind == InvestmentKind.interest &&
        expected?.kind != InvestmentKind.interest) {
      throw const FormatException('不支持新增投资利息');
    }
    if (next != null &&
        (product == null ||
            product.name.trim().isEmpty ||
            next.product != product.id)) {
      throw const FormatException('请选择投资产品');
    }
    if (next != null && product!.code.trim().isEmpty) {
      throw const FormatException('请先在产品资料中填写产品代码');
    }
    if (expected != null &&
        next != null &&
        (expected.product != next.product || expected.venue != next.venue)) {
      throw const FormatException('已有活动不能更换持仓');
    }
    final start = expected == null
        ? next!
        : next == null || compareInvestmentEvents(expected, next) <= 0
        ? expected
        : next;
    var holding = await store.precedingHolding(account, start);
    final tail = await store.activitiesFrom(account, start);
    final old = {for (final r in tail) r.event.id: r};
    final events = [
      for (final r in tail)
        if (r.event.id != id) r.event,
      ?next,
    ]..sort(compareInvestmentEvents);
    await store.write(account, id, next, product);
    if (next == null) await store.replacePosting(account, id, null, null);
    for (final event in events) {
      final result = applyInvestment(holding, event);
      if (event.kind.usesQuantity) holding = result.after;
      final prior = old[event.id];
      if (prior?.result != result || event.id == id) {
        await store.writeResult(event.id, result);
      }
      final impact = investmentImpact(event, result.saleBasis);
      if (prior == null ||
          investmentImpact(prior.event, prior.result.saleBasis) != impact ||
          prior.event.time != event.time ||
          prior.event.book != event.book ||
          prior.event.note != event.note ||
          prior.event.kind != event.kind) {
        await store.replacePosting(
          account,
          event.id,
          event,
          impact,
          keepFee: prior != null && prior.event == event && event.fee > 0,
        );
      }
    }
    final key = (product: start.product, venue: start.venue);
    final cost =
        data.portfolio.cost -
        (data.portfolio.holdings[key]?.cost ?? 0) +
        (holding?.cost ?? 0);
    if (await store.balance(account) < cost) {
      throw const FormatException('投资账户现金不足，请先记录转入资金或核对期初现金');
    }
  });
}
