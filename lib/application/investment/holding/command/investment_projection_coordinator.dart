import 'dart:convert';
import '../../../../core/money/booking_rates.dart';
import '../../../../core/money/currency.dart';
import '../../../../domain/investment/entity/investment_activity.dart';
import '../../../../domain/investment/valobj/investment_posting.dart';
import '../../../../domain/investment/valobj/investment_settlement.dart';
import '../../../../domain/investment/port/investment_ledger_port.dart';
import '../../../../domain/investment/service/investment_posting_policy.dart';
import 'port/investment_projection_store.dart';

/// Reconciles ledger identities inside the caller's application transaction.
class InvestmentProjectionCoordinator {
  const InvestmentProjectionCoordinator(this.store, this.ledger);
  final InvestmentProjectionStore store;
  final InvestmentLedgerPort ledger;
  Future<void> remove(String id) async {
    for (final p in await store.projections(id)) {
      await ledger.delete(p.transactionId);
      await store.deleteProjection(id, p.role);
    }
  }

  Future<void> synchronize(InvestmentActivity a, String accountId) async {
    final targets = const InvestmentPostingPolicy().targets(a, accountId);
    final old = {for (final p in await store.projections(a.id)) p.role: p};
    for (final role in {...old.keys, ...targets.keys}) {
      final target = targets[role];
      final signature = target == null ? null : _postingSignature(target);
      if (old[role]?.signature == signature) continue;
      if (old[role] case final prior?) {
        await ledger.delete(prior.transactionId);
        await store.deleteProjection(a.id, role);
      }
      if (target != null) {
        final id = await ledger.post(target);
        await store.saveProjection(
          InvestmentProjection(a.id, role, id, signature!),
        );
      }
    }
  }

  String _postingSignature(InvestmentPosting p) => jsonEncode([
    p.kind.name,
    p.accountId,
    p.amount.currency.code,
    p.amount.minorUnits,
    p.activity.occurredAt.millisecondsSinceEpoch,
    p.activity.bookId,
    p.activity.note,
    if (p.kind == InvestmentPostingKind.transferIn ||
        p.kind == InvestmentPostingKind.transferOut)
      _settlementSignature(p.activity.settlement!)
    else
      _ratesSignature(p.activity.rates),
  ]);

  Object _ratesSignature(BookingRates rates) => [
    rates.baseCurrency.code,
    for (final c in Currency.values)
      if (rates.rates.containsKey(c)) [c.code, rates.rates[c].toString()],
  ];
  Object _settlementSignature(InvestmentSettlement s) => [
    s.accountId,
    s.externalAmount.currency.code,
    s.externalAmount.minorUnits,
    s.platformAmount.currency.code,
    s.platformAmount.minorUnits,
    _ratesSignature(s.rates),
  ];
}
