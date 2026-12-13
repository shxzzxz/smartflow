import '../../../shared/transaction_runner.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/money/currency.dart';
import '../../../../core/money/money.dart';
import '../../../../domain/investment/entity/investment_activity.dart';
import '../../../../domain/investment/entity/investment_holding.dart';
import '../../../../domain/investment/entity/investment_platform.dart';
import '../../../../domain/investment/entity/investment_product.dart';
import '../../../../domain/investment/valobj/investment_enum.dart';
import '../../../../domain/investment/valobj/holding_key.dart';
import '../../../../domain/investment/valobj/investment_error_code.dart';
import '../../../../domain/investment/port/investment_repository.dart';
import '../../../../domain/investment/port/investment_ledger_port.dart';
import '../../../../domain/investment/service/investment_settlement_policy.dart';
import 'investment_projection_coordinator.dart';
import 'port/investment_projection_store.dart';

import 'investment_holding_command.dart';

class InvestmentHoldingAppService {
  const InvestmentHoldingAppService({
    required this.repository,
    required this.projectionStore,
    required this.ledger,
    required this.runner,
    required this.baseCurrency,
  });
  final InvestmentRepository repository;
  final InvestmentProjectionStore projectionStore;
  final InvestmentLedgerPort ledger;
  final TransactionRunner runner;
  final Currency baseCurrency;
  static const _settlement = InvestmentSettlementPolicy();
  InvestmentProjectionCoordinator get _projections =>
      InvestmentProjectionCoordinator(projectionStore, ledger);

  Future<InvestmentActivity> openHolding(
    OpenInvestmentHoldingCommand command,
  ) => runner.run(() async {
    final draft = command.product;
    final product = InvestmentProduct(
      id: draft.id,
      code: InvestmentProduct.normalizeCode(draft.code, draft.currency),
      name: draft.name,
      currency: draft.currency,
      kind: draft.kind,
      exchange: draft.exchange,
    );
    final existing = await repository.findProduct(
      product.code,
      product.currency,
      product.kind,
      exchange: product.exchange,
    );
    final resolved = product.resolveExisting(existing);
    if (existing == null) await repository.saveProduct(resolved);
    return _record(
      InvestmentActivity(
        id: command.activityId,
        key: (
          platformId: command.platformId,
          productId: resolved.id,
          venue: command.venue,
        ),
        bookId: command.bookId,
        kind: InvestmentActivityKind.opening,
        occurredAt: command.occurredAt,
        quantity: command.quantity,
        amount: command.cost,
        fee: Money.zero(resolved.currency),
        rates: command.rates,
      ),
    );
  });

  Future<InvestmentActivity> createActivity(
    CreateInvestmentActivityCommand command,
  ) => runner.run(() => _record(_activity(command.activity)));

  Future<InvestmentActivity> reviseActivity(
    ReviseInvestmentActivityCommand command,
  ) => runner.run(() => _record(_activity(command.activity), revise: true));

  InvestmentActivity _activity(InvestmentActivityDraft draft) =>
      InvestmentActivity(
        id: draft.id,
        key: draft.key,
        bookId: draft.bookId,
        kind: draft.kind,
        occurredAt: draft.occurredAt,
        quantity: draft.quantity,
        amount: draft.amount,
        fee: draft.fee,
        rates: draft.rates,
        settlement: draft.settlement,
        note: draft.note,
      );

  Future<void> setHoldingArchived(HoldingKey key, bool archived) =>
      runner.run(() async {
        final platform = await _platform(key.platformId);
        platform.ensureActive();
        final holding = await repository.holding(key);
        if (holding.activities.isEmpty) invalidInvestment();
        holding.setArchived(archived);
        await repository.saveHolding(holding);
      });

  Future<InvestmentActivity> _record(
    InvestmentActivity input, {
    bool revise = false,
  }) async {
    final holding = await repository.holding(input.key);
    final platform = await _platform(input.key.platformId);
    final account = platform.requireWritableAccount(holding.product);
    _settlement.ensureRates(input.rates, baseCurrency);
    final previous = await repository.activity(input.id);
    input.ensureHoldingIdentity(previous);
    final result = revise ? holding.revise(input) : holding.record(input);
    if (holding.changedActivities.isEmpty) return result;
    final settlementPlatform = input.settlement == null
        ? null
        : await repository.platformForAccount(input.settlement!.accountId);
    final facts = await ledger.settlementFacts(
      bookId: input.bookId,
      accountId: account.id,
      externalAccountId: input.settlement?.accountId,
    );
    _settlement.ensureAvailable(
      input,
      facts,
      settlementPlatformId: settlementPlatform,
    );
    await repository.saveHolding(holding);
    await _synchronize(holding, account.id);
    return result;
  }

  Future<void> deleteActivity(DeleteInvestmentActivityCommand command) =>
      runner.run(() async {
        final id = command.id;
        final activity = await repository.activity(id);
        if (activity == null) {
          throw BusinessException(InvestmentErrorCode.conflict);
        }
        final platform = await _platform(activity.key.platformId);
        final holding = await repository.holding(activity.key);
        final account = platform.requireWritableAccount(holding.product);
        holding.remove(id);
        await _projections.remove(id);
        await repository.saveHolding(holding);
        await _synchronize(holding, account.id);
      });

  Future<InvestmentPlatform> _platform(String id) async {
    final platform = await repository.platform(id);
    if (platform == null) {
      throw BusinessException(InvestmentErrorCode.unavailable);
    }
    return platform;
  }

  Future<void> _synchronize(InvestmentHolding holding, String accountId) async {
    for (final activity in holding.changedActivities) {
      await _projections.synchronize(activity, accountId);
    }
  }
}
