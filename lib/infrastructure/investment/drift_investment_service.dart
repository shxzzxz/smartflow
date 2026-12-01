import 'package:drift/drift.dart';
import '../../application/investment/investment_service.dart';
import '../../application/ledger/ledger_command_api.dart';
import '../../core/money/money.dart';
import '../database/app_database.dart';
import 'investment_activity_mapper.dart';

class DriftInvestmentStore implements InvestmentStore {
  DriftInvestmentStore(this.db, this.post, this.edit);
  final AppDatabase db;
  final TransactionPostingAppService post;
  final TransactionEditAppService edit;
  @override
  Stream<InvestmentAccountData> watch(String account) => db
      .customSelect(
        'SELECT id FROM accounts WHERE id = ?',
        variables: [Variable(account)],
        readsFrom: {
          db.accounts,
          db.investmentProducts,
          db.investmentActivities,
        },
      )
      .watch()
      .asyncMap((_) => db.transaction(() => load(account)));
  @override
  Future<InvestmentAccountData> load(String id) async {
    final a = await (db.select(
      db.accounts,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (a == null || a.accountProfileKey != 'investment.account') {
      throw const FormatException('投资账户不存在');
    }
    final products = await db.select(db.investmentProducts).get();
    return (
      name: a.name,
      archived: a.archivedAt != null,
      balance: a.balanceMinor,
      products: {
        for (final p in products)
          p.id: (id: p.id, name: p.name, code: p.code, market: p.market),
      },
      portfolio: await readInvestmentHoldings(db, id),
    );
  }

  RecordedActivity _record(InvestmentActivityRow r) =>
      (event: investmentEventFromRow(r), result: investmentResultFromRow(r));

  @override
  Future<RecordedActivity?> findActivity(String account, String id) async {
    final row = await (db.select(
      db.investmentActivities,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    if (row != null && row.accountId != account) {
      throw const FormatException('活动不属于当前账户');
    }
    return row == null ? null : _record(row);
  }

  Expression<bool> _scope(
    $InvestmentActivitiesTable r,
    String account,
    InvestmentEvent e,
  ) =>
      r.accountId.equals(account) &
      r.productId.equals(e.product) &
      r.venue.equals(e.venue.name);

  @override
  Future<Holding?> precedingHolding(
    String account,
    InvestmentEvent start,
  ) async {
    final row =
        await (db.select(db.investmentActivities)
              ..where(
                (r) =>
                    _scope(r, account, start) &
                    (r.quantityMicros.isBiggerThanValue(0) |
                        r.kind.equals(InvestmentKind.opening.name)) &
                    (r.occurredAt.isSmallerThanValue(start.time) |
                        (r.occurredAt.equals(start.time) &
                            r.id.isSmallerThanValue(start.id))),
              )
              ..orderBy([
                (r) => OrderingTerm.desc(r.occurredAt),
                (r) => OrderingTerm.desc(r.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : investmentResultFromRow(row).after;
  }

  @override
  Future<List<RecordedActivity>> activitiesFrom(
    String account,
    InvestmentEvent start,
  ) async {
    final rows =
        await (db.select(db.investmentActivities)..where(
              (r) =>
                  _scope(r, account, start) &
                  (r.occurredAt.isBiggerThanValue(start.time) |
                      (r.occurredAt.equals(start.time) &
                          r.id.isBiggerOrEqualValue(start.id))),
            ))
            .get();
    return rows.map(_record).toList();
  }

  @override
  Future<void> writeResult(String id, InvestmentResult result) async {
    await (db.update(
      db.investmentActivities,
    )..where((r) => r.id.equals(id))).write(
      InvestmentActivitiesCompanion(
        quantityAfterMicros: Value(result.after.quantity),
        costAfterMinor: Value(result.after.cost),
        saleBasisMinor: Value(result.saleBasis),
      ),
    );
  }

  @override
  Stream<List<InvestmentEvent>> watchHoldingActivities(
    String account,
    HoldingKey key,
  ) =>
      (db.select(db.investmentActivities)
            ..where(
              (t) =>
                  t.accountId.equals(account) &
                  t.productId.equals(key.product) &
                  t.venue.equals(key.venue.name),
            )
            ..orderBy([
              (t) => OrderingTerm.desc(t.occurredAt),
              (t) => OrderingTerm.desc(t.id),
            ]))
          .watch()
          .map((rows) => rows.map(investmentEventFromRow).toList());

  @override
  Future<void> putProduct(InvestmentProduct p) async {
    await db
        .into(db.investmentProducts)
        .insertOnConflictUpdate(
          InvestmentProductRow(
            id: p.id,
            name: p.name,
            code: p.code,
            market: p.market,
          ),
        );
  }

  @override
  Future<void> write(
    String account,
    String id,
    InvestmentEvent? next,
    InvestmentProduct? product,
  ) async {
    if (next != null && product != null) {
      await db
          .into(db.investmentProducts)
          .insert(
            InvestmentProductRow(
              id: product.id,
              name: product.name,
              code: product.code,
              market: product.market,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      await db
          .into(db.investmentActivities)
          .insertOnConflictUpdate(
            InvestmentActivityRow(
              id: id,
              accountId: account,
              productId: product.id,
              bookId: next.book,
              kind: next.kind.name,
              venue: next.venue.name,
              occurredAt: next.time,
              quantityMicros: next.quantity,
              amountMinor: next.amount,
              feeMinor: next.fee,
              note: next.note,
              quantityAfterMicros: 0,
              costAfterMinor: 0,
              saleBasisMinor: 0,
            ),
          );
    } else {
      await (db.delete(
        db.investmentActivities,
      )..where((t) => t.accountId.equals(account) & t.id.equals(id))).go();
    }
  }

  @override
  Future<void> replacePosting(
    String account,
    String key,
    InvestmentEvent? event,
    InvestmentImpact? impact, {
    bool keepFee = false,
  }) async {
    final owned = db.select(db.transactions)
      ..where(
        (t) =>
            t.ownerType.equals(TransactionOwnership.investmentActivity) &
            t.ownerId.equals(key),
      );
    if (keepFee) {
      final category =
          await (db.select(db.accounts)..where(
                (a) => a.systemKey.equalsValue(SystemKey.investmentCost),
              ))
              .getSingle();
      final fees = db.selectOnly(db.entries)
        ..addColumns([db.entries.transactionId])
        ..where(db.entries.accountId.equals(category.id));
      owned.where((t) => t.id.isNotInQuery(fees));
    }
    for (final tx in await owned.get()) {
      await edit.deleteTransaction(
        DeleteTransactionCommand(transactionId: tx.id),
      );
    }
    if (event != null && impact != null) {
      await _post(account, event, impact, keepFee: keepFee);
    }
  }

  @override
  Future<int> balance(String account) async => (await (db.select(
    db.accounts,
  )..where((t) => t.id.equals(account))).getSingle()).balanceMinor;
  Future<void> _post(
    String account,
    InvestmentEvent e,
    InvestmentImpact i, {
    required bool keepFee,
  }) async {
    final owner = TransactionOwnership(
      ownerType: TransactionOwnership.investmentActivity,
      ownerId: e.id,
    );
    if (i.opening > 0) {
      await post.createOpeningBalance(
        CreateOpeningBalanceCommand(
          bookId: e.book,
          accountId: account,
          amount: Money(minorUnits: i.opening),
          occurredAt: e.time,
          ownership: owner,
          note: '期初持仓',
        ),
      );
    }
    for (final (key, value, income) in [
      (SystemKey.capitalGain, i.gain, true),
      (SystemKey.capitalLoss, -i.gain, false),
      (SystemKey.distributionIncome, i.dividend, true),
      (SystemKey.investmentInterest, i.interest, true),
      if (!keepFee) (SystemKey.investmentCost, i.fee, false),
    ]) {
      if (value <= 0) continue;
      final category = await (db.select(
        db.accounts,
      )..where((t) => t.systemKey.equalsValue(key))).getSingle();
      final amount = Money(minorUnits: value);
      final categories = singleAllocation(
            accountId: category.id,
            amount: amount,
          ),
          settlements = singleAllocation(accountId: account, amount: amount);
      if (income) {
        await post.createIncome(
          CreateIncomeCommand(
            bookId: e.book,
            amount: amount,
            categoryAllocations: categories,
            settlementAllocations: settlements,
            occurredAt: e.time,
            ownership: owner,
            note: e.venue.operationLabel(e.kind),
          ),
        );
      } else {
        await post.createExpense(
          CreateExpenseCommand(
            bookId: e.book,
            amount: amount,
            categoryAllocations: categories,
            settlementAllocations: settlements,
            occurredAt: e.time,
            ownership: owner,
            note: e.note ?? e.venue.operationLabel(e.kind),
          ),
        );
      }
    }
  }
}
