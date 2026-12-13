import 'dart:convert';
import 'package:drift/drift.dart';
import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../domain/investment/valobj/holding_key.dart';
import '../../domain/investment/valobj/holding_state.dart';
import '../../domain/investment/valobj/investment_account.dart';
import '../../domain/investment/entity/investment_activity.dart';
import '../../domain/investment/valobj/investment_enum.dart';
import '../../domain/investment/entity/investment_platform.dart';
import '../../domain/investment/entity/investment_product.dart';
import '../../domain/investment/port/investment_repository.dart';
import '../../domain/investment/entity/investment_holding.dart';
import '../../domain/investment/valobj/investment_error_code.dart';
import '../../domain/ledger/valobj/ledger_enum.dart';
import '../../core/error/app_exception.dart';
import '../../application/investment/portfolio/query/investment_snapshot.dart';
import '../../application/investment/platform/query/investment_platform_read_models.dart';
import '../../application/investment/portfolio/query/port/investment_portfolio_query_source.dart';
import '../../application/investment/holding/command/port/investment_projection_store.dart';
import '../../application/investment/holding/query/investment_holding_read_models.dart';
import '../../application/investment/holding/query/port/investment_holding_query_source.dart';
import '../../application/investment/platform/query/port/investment_platform_query_source.dart';
import '../../application/investment/product/query/port/investment_product_query_source.dart';
import '../../application/investment/portfolio/query/investment_form_data.dart';
import '../../application/investment/portfolio/query/port/investment_form_source.dart';
import '../ledger/mapper/account_mapper.dart';
import '../database/app_database.dart';
import 'investment_fact_codec.dart';

class DriftInvestmentRepository
    implements
        InvestmentRepository,
        InvestmentPortfolioQuerySource,
        InvestmentProjectionStore,
        InvestmentHoldingQuerySource,
        InvestmentPlatformQuerySource,
        InvestmentProductQuerySource,
        InvestmentFormSource {
  const DriftInvestmentRepository(this.db);
  final AppDatabase db;

  @override
  Future<InvestmentSnapshot> snapshot() => _snapshot();

  Future<InvestmentSnapshot> _snapshot({
    HoldingKey? holdingKey,
    bool includeHoldings = true,
    bool includeAccounts = true,
    String? accountPlatformId,
  }) => db.transaction(() async {
    final platforms = await db.select(db.investmentPlatforms).get();
    final products = await db.select(db.investmentProducts).get();
    final holdingsQuery = db.select(db.investmentHoldings);
    if (holdingKey != null) {
      holdingsQuery.where(
        (r) =>
            r.platformId.equals(holdingKey.platformId) &
            r.productId.equals(holdingKey.productId) &
            r.venue.equalsValue(holdingKey.venue),
      );
    }
    final holdings = includeHoldings
        ? await holdingsQuery.get()
        : <InvestmentHoldingRow>[];
    final accountsQuery = db.select(db.investmentPlatformAccounts);
    if (accountPlatformId != null) {
      accountsQuery.where((r) => r.platformId.equals(accountPlatformId));
    }
    final accounts = includeAccounts
        ? await accountsQuery.join([
            innerJoin(
              db.accounts,
              db.accounts.id.equalsExp(db.investmentPlatformAccounts.accountId),
            ),
          ]).get()
        : <TypedResult>[];
    return InvestmentSnapshot(
      platforms: [
        for (final r in platforms)
          InvestmentPlatformSummary(
            id: r.id,
            name: r.name,
            archived: r.archived,
          ),
      ],
      products: products.map(_product).toList(),
      holdings: [
        for (final r in holdings)
          HoldingState(
            (platformId: r.platformId, productId: r.productId, venue: r.venue),
            quantity: r.quantity,
            cost: r.cost,
            archived: r.archived,
          ),
      ],
      accounts: [for (final r in accounts) _account(r)],
    );
  });

  @override
  Future<List<InvestmentPlatformSummary>> platforms() async => [
    for (final row in await db.select(db.investmentPlatforms).get())
      InvestmentPlatformSummary(
        id: row.id,
        name: row.name,
        archived: row.archived,
      ),
  ];

  @override
  Future<List<InvestmentProduct>> products() async =>
      (await db.select(db.investmentProducts).get()).map(_product).toList();

  @override
  Stream<void> watchPlatformChanges() => db
      .customSelect('SELECT 1', readsFrom: {db.investmentPlatforms})
      .watch()
      .map((_) {});

  @override
  Stream<void> watchHoldingChanges(HoldingKey key) => db
      .customSelect(
        '''
SELECT
  platform.name AS platform_name,
  platform.archived AS platform_archived,
  product.name AS product_name,
  product.code AS product_code,
  product.currency_code AS product_currency,
  product.kind AS product_kind,
  product.exchange AS product_exchange,
  holding.quantity AS holding_quantity,
  holding.cost AS holding_cost,
  holding.archived AS holding_archived,
  activity.*
FROM investment_platforms platform
LEFT JOIN investment_holdings holding
  ON holding.platform_id = platform.id
  AND holding.product_id = ? AND holding.venue = ?
LEFT JOIN investment_products product ON product.id = holding.product_id
LEFT JOIN investment_activities activity ON activity.holding_id = holding.id
WHERE platform.id = ?
ORDER BY activity.occurred_at, activity.id
''',
        variables: [
          Variable<String>(key.productId),
          Variable<String>(key.venue.name),
          Variable<String>(key.platformId),
        ],
        readsFrom: {
          db.investmentPlatforms,
          db.investmentProducts,
          db.investmentHoldings,
          db.investmentActivities,
        },
      )
      .watch()
      .map((rows) => jsonEncode([for (final row in rows) row.data]))
      .distinct()
      .map((_) {});

  @override
  Future<InvestmentHoldingSnapshot?> holdingSnapshot(HoldingKey key) =>
      db.transaction(() async {
        final row =
            await (db.select(db.investmentHoldings)..where(
                  (r) =>
                      r.platformId.equals(key.platformId) &
                      r.productId.equals(key.productId) &
                      r.venue.equalsValue(key.venue),
                ))
                .getSingleOrNull();
        if (row == null) return null;
        final product = await this.product(key.productId);
        final platform = await (db.select(
          db.investmentPlatforms,
        )..where((r) => r.id.equals(key.platformId))).getSingleOrNull();
        if (product == null || platform == null) return null;
        return InvestmentHoldingSnapshot(
          platform: InvestmentPlatformSummary(
            id: platform.id,
            name: platform.name,
            archived: platform.archived,
          ),
          product: product,
          holding: HoldingState(
            key,
            quantity: row.quantity,
            cost: row.cost,
            archived: row.archived,
          ),
          activities: await activities(key),
        );
      });

  @override
  Future<InvestmentFormData> formData({
    String? activityId,
    String? platformId,
    String? productId,
    HoldingVenue? venue,
  }) => db.transaction(() async {
    final activity = activityId == null
        ? null
        : await this.activity(activityId);
    final selectedPlatform = activity?.key.platformId ?? platformId;
    final key =
        activity?.key ??
        (platformId != null && productId != null && venue != null
            ? (platformId: platformId, productId: productId, venue: venue)
            : null);
    final snapshot = await _snapshot(
      holdingKey: key,
      includeHoldings: key != null,
      includeAccounts: selectedPlatform != null,
      accountPlatformId: selectedPlatform,
    );
    final accounts =
        await (db.select(db.accounts)..where(
              (a) =>
                  a.accountType.equalsValue(AccountType.asset) &
                  a.archivedAt.isNull(),
            ))
            .get();
    return InvestmentFormData(
      snapshot: snapshot,
      activity: activity,
      accounts: accounts.map(mapAccount).toList(),
    );
  });

  InvestmentAccount _account(TypedResult row) {
    final link = row.readTable(db.investmentPlatformAccounts);
    final account = row.readTable(db.accounts);
    return InvestmentAccount(
      id: account.id,
      platformId: link.platformId,
      currency: Currency.parse(account.currencyCode),
      balance: Money(
        minorUnits: account.balanceMinor,
        currency: Currency.parse(account.currencyCode),
      ),
      archived: account.archivedAt != null,
    );
  }

  @override
  Stream<void> watchChanges() => db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          db.investmentPlatforms,
          db.investmentProducts,
          db.investmentPlatformAccounts,
          db.investmentHoldings,
          db.investmentActivities,
          db.accounts,
        },
      )
      .watch()
      .map((_) {});

  @override
  Future<InvestmentPlatform?> platform(String id) async {
    final row = await (db.select(
      db.investmentPlatforms,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final accounts =
        await (db.select(
          db.investmentPlatformAccounts,
        )..where((r) => r.platformId.equals(id))).join([
          innerJoin(
            db.accounts,
            db.accounts.id.equalsExp(db.investmentPlatformAccounts.accountId),
          ),
        ]).get();
    return InvestmentPlatform(
      id: row.id,
      name: row.name,
      archived: row.archived,
      accounts: List.unmodifiable(accounts.map(_account)),
    );
  }

  @override
  Future<String?> platformForAccount(String accountId) async =>
      (await (db.select(
            db.investmentPlatformAccounts,
          )..where((r) => r.accountId.equals(accountId))).getSingleOrNull())
          ?.platformId;

  @override
  Future<void> savePlatform(InvestmentPlatform platform) async {
    await db
        .into(db.investmentPlatforms)
        .insertOnConflictUpdate(
          InvestmentPlatformsCompanion.insert(
            id: platform.id,
            name: platform.name,
            archived: Value(platform.archived),
          ),
        );
    final savedAccounts = await (db.select(
      db.investmentPlatformAccounts,
    )..where((r) => r.platformId.equals(platform.id))).get();
    for (final account in platform.accounts) {
      if (savedAccounts.any((a) => a.accountId == account.id)) continue;
      await db
          .into(db.investmentPlatformAccounts)
          .insert(
            InvestmentPlatformAccountsCompanion.insert(
              platformId: platform.id,
              currencyCode: account.currency.code,
              accountId: account.id,
            ),
          );
    }
  }

  @override
  Future<InvestmentProduct?> product(String id) async {
    final row = await (db.select(
      db.investmentProducts,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    return row == null ? null : _product(row);
  }

  @override
  Future<InvestmentHolding> holding(HoldingKey key) async {
    final product = await this.product(key.productId);
    if (product == null) {
      throw BusinessException(InvestmentErrorCode.unavailable);
    }
    final row =
        await (db.select(db.investmentHoldings)..where(
              (r) =>
                  r.platformId.equals(key.platformId) &
                  r.productId.equals(key.productId) &
                  r.venue.equalsValue(key.venue),
            ))
            .getSingleOrNull();
    return InvestmentHolding(
      product: product,
      key: key,
      activities: await activities(key),
      state: row == null
          ? null
          : HoldingState(
              key,
              quantity: row.quantity,
              cost: row.cost,
              archived: row.archived,
            ),
    );
  }

  @override
  Future<void> saveHolding(InvestmentHolding holding) async {
    for (final id in holding.deletedActivityIds) {
      await _deleteActivity(id);
    }
    for (final activity in holding.changedActivities) {
      await _saveActivity(activity);
    }
    final saved =
        await (db.select(db.investmentHoldings)..where(
              (r) =>
                  r.platformId.equals(holding.key.platformId) &
                  r.productId.equals(holding.key.productId) &
                  r.venue.equalsValue(holding.key.venue),
            ))
            .getSingleOrNull();
    if (saved == null ||
        saved.quantity != holding.state.quantity ||
        saved.cost != holding.state.cost ||
        saved.archived != holding.state.archived ||
        saved.currencyCode != holding.product.currency.code) {
      await _saveHoldingState(holding.state, holding.product.currency.code);
    }
  }

  @override
  Future<InvestmentProduct?> findProduct(
    String code,
    Currency currency,
    InvestmentProductKind kind, {
    SecurityExchange? exchange,
  }) async {
    final row =
        await (db.select(db.investmentProducts)
              ..where(
                (r) =>
                    r.code.equals(code) &
                    r.currencyCode.equals(currency.code) &
                    r.kind.equalsValue(kind) &
                    (exchange == null
                        ? r.exchange.isNull()
                        : r.exchange.equals(exchange.code)),
              )
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : _product(row);
  }

  InvestmentProduct _product(InvestmentProductRow r) => InvestmentProduct(
    id: r.id,
    code: r.code,
    name: r.name,
    currency: Currency.parse(r.currencyCode),
    kind: r.kind,
    exchange: r.exchange == null ? null : SecurityExchange.parse(r.exchange!),
  );

  @override
  Future<void> saveProduct(InvestmentProduct p) => db
      .into(db.investmentProducts)
      .insertOnConflictUpdate(
        InvestmentProductsCompanion.insert(
          id: p.id,
          code: p.code,
          name: p.name,
          currencyCode: p.currency.code,
          kind: p.kind,
          exchange: Value(p.exchange?.code),
        ),
      );

  Future<List<InvestmentActivity>> activities(HoldingKey key) async =>
      (await (db.select(db.investmentActivities)
                ..where((r) => r.holdingId.equals(holdingIdFor(key)))
                ..orderBy([
                  (r) => OrderingTerm.asc(r.occurredAt),
                  (r) => OrderingTerm.asc(r.id),
                ]))
              .get())
          .map((r) => _activity(r, key))
          .toList();

  @override
  Future<InvestmentActivity?> activity(String id) async {
    final row = await (db.select(
      db.investmentActivities,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final holding = await (db.select(
      db.investmentHoldings,
    )..where((r) => r.id.equals(row.holdingId))).getSingle();
    final key = (
      platformId: holding.platformId,
      productId: holding.productId,
      venue: holding.venue,
    );
    return _activity(row, key);
  }

  InvestmentActivity _activity(InvestmentActivityRow r, HoldingKey key) =>
      InvestmentActivity(
        id: r.id,
        key: key,
        bookId: r.bookId,
        kind: r.kind,
        occurredAt: r.occurredAt,
        quantity: r.quantity,
        amount: Money(
          minorUnits: r.amountMinor,
          currency: Currency.parse(r.currencyCode),
        ),
        fee: Money(
          minorUnits: r.feeMinor,
          currency: Currency.parse(r.currencyCode),
        ),
        rates: decodeInvestmentRates(
          jsonDecode(r.ratesJson) as Map<String, dynamic>,
        ),
        settlement: decodeInvestmentSettlement(r.settlementJson),
        note: r.note,
        version: r.version,
        carriedCost: r.carriedCost,
      );

  Future<void> _saveActivity(InvestmentActivity a) => db
      .into(db.investmentActivities)
      .insertOnConflictUpdate(
        InvestmentActivitiesCompanion.insert(
          id: a.id,
          holdingId: holdingIdFor(a.key),
          bookId: a.bookId,
          kind: a.kind,
          occurredAt: a.occurredAt,
          quantity: a.quantity,
          amountMinor: a.amount.minorUnits,
          feeMinor: a.fee.minorUnits,
          currencyCode: a.amount.currency.code,
          ratesJson: jsonEncode(encodeInvestmentRates(a.rates)),
          settlementJson: Value(encodeInvestmentSettlement(a.settlement)),
          note: Value(a.note),
          version: a.version,
          carriedCost: a.carriedCost,
        ),
      );

  Future<void> _deleteActivity(String id) async {
    await (db.delete(
      db.investmentActivities,
    )..where((r) => r.id.equals(id))).go();
  }

  Future<void> _saveHoldingState(HoldingState h, String currencyCode) => db
      .into(db.investmentHoldings)
      .insertOnConflictUpdate(
        InvestmentHoldingsCompanion.insert(
          id: h.id,
          platformId: h.key.platformId,
          productId: h.key.productId,
          venue: h.key.venue,
          quantity: h.quantity,
          cost: h.cost,
          currencyCode: currencyCode,
          archived: Value(h.archived),
        ),
      );

  @override
  Future<List<InvestmentProjection>> projections(String activityId) async =>
      (await (db.select(
            db.investmentProjections,
          )..where((r) => r.activityId.equals(activityId))).get())
          .map(
            (r) => InvestmentProjection(
              r.activityId,
              r.role,
              r.transactionId,
              r.signature,
            ),
          )
          .toList();

  @override
  Future<void> saveProjection(InvestmentProjection p) => db
      .into(db.investmentProjections)
      .insertOnConflictUpdate(
        InvestmentProjectionsCompanion.insert(
          activityId: p.activityId,
          role: p.role,
          transactionId: p.transactionId,
          signature: p.signature,
        ),
      );

  @override
  Future<void> deleteProjection(String activityId, String role) async {
    await (db.delete(db.investmentProjections)
          ..where((r) => r.activityId.equals(activityId) & r.role.equals(role)))
        .go();
  }
}
