import 'package:drift/drift.dart';
import 'package:rational/rational.dart';
import 'package:uuid/uuid.dart';

import '../../../core/money/money.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/booking_rates.dart';
import '../../../domain/ledger/entity/account.dart';
import '../../../domain/ledger/entity/entry.dart';
import '../../../domain/ledger/entity/transaction_group.dart';
import '../../../domain/ledger/entity/transaction.dart';
import '../../../domain/ledger/entity/transaction_line.dart';
import '../../../domain/ledger/valobj/ledger_enum.dart';
import '../../../domain/ledger/port/transaction_group_repository.dart';
import '../../../domain/ledger/port/transaction_repository.dart';
import '../../../domain/ledger/service/mutation/transaction_group_rewrite_plan.dart';
import '../../database/app_database.dart';
import '../mapper/account_mapper.dart';
import '../mapper/entry_mapper.dart';
import '../mapper/transaction_line_mapper.dart';
import '../mapper/transaction_mapper.dart';

class DriftPostingRepository
    implements TransactionRepository, TransactionGroupRepository {
  const DriftPostingRepository(this._database);

  final AppDatabase _database;

  static const _uuid = Uuid();

  Future<List<Account>> findAccountsByIds(Set<String> ids) async {
    if (ids.isEmpty) {
      return const [];
    }

    final rows = await (_database.select(
      _database.accounts,
    )..where((account) => account.id.isIn(ids))).get();

    return rows.map(mapAccount).toList();
  }

  @override
  Future<Transaction?> findById(String transactionId) async {
    final row = await (_database.select(
      _database.transactions,
    )..where((row) => row.id.equals(transactionId))).getSingleOrNull();
    if (row == null) return null;
    final rates = await _loadRates({transactionId});
    return mapTransaction(row, bookingRates: rates[transactionId]!);
  }

  @override
  Future<Transaction?> findCompleteById(String transactionId) async {
    final rows = await _findCompleteTransactionsByIds({transactionId});
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<TransactionGroup?> findByTransactionId(String transactionId) async {
    final tx = await findById(transactionId);
    if (tx == null) return null;
    return findByParentId(tx.parentTransactionId ?? tx.id);
  }

  @override
  Future<TransactionGroup?> findByParentId(String parentTransactionId) async {
    final rows =
        await (_database.select(_database.transactions)..where(
              (row) =>
                  row.id.equals(parentTransactionId) |
                  row.parentTransactionId.equals(parentTransactionId),
            ))
            .get();
    if (rows.isEmpty) return null;

    final complete = await _findCompleteTransactionsByIds({
      for (final row in rows) row.id,
    });
    Transaction? parent;
    final children = <Transaction>[];
    for (final tx in complete) {
      if (tx.parentTransactionId == null) {
        parent = tx;
      } else {
        children.add(tx);
      }
    }
    if (parent == null) return null;
    return TransactionGroup(
      parentTransaction: parent,
      childTransactions: children,
    );
  }

  @override
  Future<void> save(Transaction transaction) {
    return _saveTransaction(transaction);
  }

  @override
  Future<void> saveAll(Iterable<Transaction> transactions) {
    return Future.forEach<Transaction>(transactions, _saveTransaction);
  }

  @override
  Future<void> updateAll(Iterable<Transaction> transactions) {
    // 轻量更新只允许改交易头。分项和分录必须通过 applyRewrite 整体替换，
    // 否则会绕过交易组派生量的重算。
    return Future.forEach<Transaction>(transactions, updateTransaction);
  }

  @override
  Future<Map<String, int>> countEntriesByAccount(Set<String> accountIds) async {
    if (accountIds.isEmpty) {
      return const {};
    }

    final countExpr = _database.entries.id.count();
    final rows =
        await (_database.selectOnly(_database.entries)
              ..addColumns([_database.entries.accountId, countExpr])
              ..where(_database.entries.accountId.isIn(accountIds))
              ..groupBy([_database.entries.accountId]))
            .get();
    return {
      for (final row in rows)
        row.read(_database.entries.accountId)!: row.read(countExpr) ?? 0,
    };
  }

  @override
  Future<Map<String, int>> countAdvanceExpenseRefs(
    Set<String> accountIds,
  ) async {
    if (accountIds.isEmpty) {
      return const {};
    }

    final refColumn = _database.transactionLines.accountId;
    final countExpr = _database.transactionLines.id.count();
    final rows =
        await (_database.selectOnly(_database.transactionLines)
              ..addColumns([refColumn, countExpr])
              ..where(
                refColumn.isIn(accountIds) &
                    _database.transactionLines.role.isInValues(const {
                      TransactionRole.advanceExpenseCategory,
                      TransactionRole.advanceSelfBorne,
                    }),
              )
              ..groupBy([refColumn]))
            .get();
    return {
      for (final row in rows)
        if (row.read(refColumn) case final String accountId)
          accountId: row.read(countExpr) ?? 0,
    };
  }

  @override
  Future<void> applyRewrite(TransactionGroupRewritePlan plan) async {
    await Future.forEach<Transaction>(plan.rowUpdates, updateTransaction);
    await Future.forEach<TransactionRewrite>(
      plan.rewrites,
      (rewrite) => _rewriteTransaction(rewrite.after),
    );
  }

  @override
  Future<void> deleteGroup(String parentTransactionId) async {
    final rows =
        await (_database.selectOnly(_database.transactions)
              ..addColumns([_database.transactions.id])
              ..where(
                _database.transactions.id.equals(parentTransactionId) |
                    _database.transactions.parentTransactionId.equals(
                      parentTransactionId,
                    ),
              ))
            .get();
    await _deleteTransactions({
      for (final row in rows) row.read(_database.transactions.id)!,
    });
  }

  @override
  Future<void> deleteChild(String childTransactionId) {
    return _deleteTransactions({childTransactionId});
  }

  Future<void> _deleteTransactions(Set<String> transactionIds) async {
    if (transactionIds.isEmpty) return;
    await (_database.delete(
      _database.transactionBookingRates,
    )..where((r) => r.transactionId.isIn(transactionIds))).go();
    await (_database.delete(
      _database.entries,
    )..where((row) => row.transactionId.isIn(transactionIds))).go();
    await (_database.delete(
      _database.transactionLines,
    )..where((row) => row.transactionId.isIn(transactionIds))).go();
    await (_database.delete(
      _database.transactionTags,
    )..where((row) => row.transactionId.isIn(transactionIds))).go();
    await (_database.delete(
      _database.transactions,
    )..where((row) => row.id.isIn(transactionIds))).go();
  }

  Future<void> _saveTransaction(Transaction transaction) async {
    await _replaceRates(transaction);
    final exists =
        await (_database.selectOnly(_database.transactions)
              ..addColumns([_database.transactions.id])
              ..where(_database.transactions.id.equals(transaction.id)))
            .getSingleOrNull();
    if (exists != null) {
      await updateTransaction(transaction);
      await _syncTransactionLines(transaction, now: DateTime.now());
      return;
    }

    final now = DateTime.now();
    final transactionId = transaction.id;
    await _database
        .into(_database.transactions)
        .insert(
          TransactionsCompanion.insert(
            bookId: Value(transaction.bookId),
            id: transactionId,
            businessPurpose: transaction.businessPurpose,
            occurredAt: transaction.occurredAt,
            postedAt: transaction.postedAt,
            primaryAmountMinor: transaction.primaryAmount.minorUnits,
            currencyCode: Value(transaction.primaryAmount.currency.code),
            baseAmountMinor: transaction.baseAmount.minorUnits,
            sourceKind: transaction.sourceKind,
            ownerType: Value(transaction.ownership?.ownerType),
            ownerId: Value(transaction.ownership?.ownerId),
            counterpartyId: Value(transaction.counterpartyId),
            note: Value(transaction.note),
            parentTransactionId: Value(transaction.parentTransactionId),
            isExcludedFromStats: Value(transaction.isExcludedFromStats),
            isExcludedFromBudget: Value(transaction.isExcludedFromBudget),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    await _database.batch((batch) {
      batch.insertAll(
        _database.transactionLines,
        transaction.lines.map(
          (line) => transactionLineCompanion(
            line,
            transactionId: transactionId,
            id: line.id.isEmpty ? _uuid.v7() : line.id,
            now: now,
          ),
        ),
      );
      batch.insertAll(
        _database.entries,
        transaction.entries.map(
          (entry) => EntriesCompanion.insert(
            id: entry.id.isEmpty ? _uuid.v7() : entry.id,
            transactionId: transactionId,
            accountId: entry.accountId,
            direction: entry.direction,
            amountMinor: entry.amount.minorUnits,
            baseAmountMinor: entry.baseAmount.minorUnits,
            currencyCode: Value(entry.amount.currency.code),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        ),
      );
    });
  }

  Future<void> _rewriteTransaction(Transaction transaction) async {
    await _replaceRates(transaction);
    await updateTransaction(transaction);
    await (_database.delete(
      _database.entries,
    )..where((row) => row.transactionId.equals(transaction.id))).go();
    await (_database.delete(
      _database.transactionLines,
    )..where((row) => row.transactionId.equals(transaction.id))).go();

    final now = DateTime.now();
    await _database.batch((batch) {
      batch.insertAll(
        _database.transactionLines,
        transaction.lines.map(
          (line) => transactionLineCompanion(
            line,
            transactionId: transaction.id,
            id: line.id.isEmpty ? _uuid.v7() : line.id,
            now: now,
          ),
        ),
      );
      batch.insertAll(
        _database.entries,
        transaction.entries.map(
          (entry) => EntriesCompanion.insert(
            id: entry.id.isEmpty ? _uuid.v7() : entry.id,
            transactionId: transaction.id,
            accountId: entry.accountId,
            direction: entry.direction,
            amountMinor: entry.amount.minorUnits,
            baseAmountMinor: entry.baseAmount.minorUnits,
            currencyCode: Value(entry.amount.currency.code),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        ),
      );
    });
  }

  Future<void> _syncTransactionLines(
    Transaction transaction, {
    required DateTime now,
  }) async {
    for (final line in transaction.lines) {
      await _upsertLine(transaction.id, line, now: now);
    }
    for (final entry in transaction.entries) {
      await _upsertEntry(transaction.id, entry, now: now);
    }
  }

  Future<void> _upsertLine(
    String transactionId,
    TransactionLine line, {
    required DateTime now,
  }) async {
    final lineId = line.id.isEmpty ? _uuid.v7() : line.id;
    final exists =
        await (_database.selectOnly(_database.transactionLines)
              ..addColumns([_database.transactionLines.id])
              ..where(_database.transactionLines.id.equals(lineId)))
            .getSingleOrNull();
    if (exists == null) {
      await _database
          .into(_database.transactionLines)
          .insert(
            transactionLineCompanion(
              line,
              transactionId: transactionId,
              id: lineId,
              now: now,
            ),
          );
      return;
    }
    await (_database.update(
      _database.transactionLines,
    )..where((row) => row.id.equals(lineId))).write(
      TransactionLinesCompanion(
        transactionId: Value(transactionId),
        lineNo: Value(line.lineNo),
        role: Value(line.role),
        accountId: Value(line.accountId),
        amountMinor: Value(line.amount.minorUnits),
        baseAmountMinor: Value(line.baseAmount.minorUnits),
        currencyCode: Value(line.amount.currency.code),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> _upsertEntry(
    String transactionId,
    Entry entry, {
    required DateTime now,
  }) async {
    final entryId = entry.id.isEmpty ? _uuid.v7() : entry.id;
    final exists =
        await (_database.selectOnly(_database.entries)
              ..addColumns([_database.entries.id])
              ..where(_database.entries.id.equals(entryId)))
            .getSingleOrNull();
    if (exists == null) {
      await _database
          .into(_database.entries)
          .insert(
            EntriesCompanion.insert(
              id: entryId,
              transactionId: transactionId,
              accountId: entry.accountId,
              direction: entry.direction,
              amountMinor: entry.amount.minorUnits,
              baseAmountMinor: entry.baseAmount.minorUnits,
              currencyCode: Value(entry.amount.currency.code),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      return;
    }
    await (_database.update(
      _database.entries,
    )..where((row) => row.id.equals(entryId))).write(
      EntriesCompanion(
        transactionId: Value(transactionId),
        accountId: Value(entry.accountId),
        direction: Value(entry.direction),
        amountMinor: Value(entry.amount.minorUnits),
        baseAmountMinor: Value(entry.baseAmount.minorUnits),
        currencyCode: Value(entry.amount.currency.code),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> updateTransaction(Transaction transaction) async {
    final now = DateTime.now();
    await (_database.update(
      _database.transactions,
    )..where((t) => t.id.equals(transaction.id))).write(
      TransactionsCompanion(
        bookId: Value(transaction.bookId),
        businessPurpose: Value(transaction.businessPurpose),
        occurredAt: Value(transaction.occurredAt),
        postedAt: Value(transaction.postedAt),
        primaryAmountMinor: Value(transaction.primaryAmount.minorUnits),
        baseAmountMinor: Value(transaction.baseAmount.minorUnits),
        currencyCode: Value(transaction.primaryAmount.currency.code),
        sourceKind: Value(transaction.sourceKind),
        ownerType: Value(transaction.ownership?.ownerType),
        ownerId: Value(transaction.ownership?.ownerId),
        counterpartyId: Value(transaction.counterpartyId),
        note: Value(transaction.note),
        parentTransactionId: Value(transaction.parentTransactionId),
        isExcludedFromStats: Value(transaction.isExcludedFromStats),
        isExcludedFromBudget: Value(transaction.isExcludedFromBudget),
        updatedAt: Value(now),
      ),
    );
  }

  Future<List<Transaction>> _findCompleteTransactionsByIds(
    Set<String> ids,
  ) async {
    if (ids.isEmpty) return const [];
    final rows = await (_database.select(
      _database.transactions,
    )..where((row) => row.id.isIn(ids))).get();
    if (rows.isEmpty) return const [];

    final entryRows =
        await (_database.select(_database.entries)
              ..where((row) => row.transactionId.isIn(ids))
              ..orderBy([(row) => OrderingTerm.asc(row.id)]))
            .get();
    final lineRows =
        await (_database.select(_database.transactionLines)
              ..where((row) => row.transactionId.isIn(ids))
              ..orderBy([(row) => OrderingTerm.asc(row.lineNo)]))
            .get();

    final rates = await _loadRates(rows.map((row) => row.id).toSet());
    final entriesByTx = <String, List<Entry>>{};
    for (final row in entryRows) {
      entriesByTx
          .putIfAbsent(row.transactionId, () => <Entry>[])
          .add(mapEntry(row));
    }
    final linesByTx = <String, List<TransactionLine>>{};
    for (final row in lineRows) {
      linesByTx
          .putIfAbsent(row.transactionId, () => <TransactionLine>[])
          .add(mapTransactionLine(row));
    }
    return [
      for (final row in rows)
        mapTransaction(row, bookingRates: rates[row.id]!).copyWith(
          lines: List.unmodifiable(linesByTx[row.id] ?? const []),
          entries: List.unmodifiable(entriesByTx[row.id] ?? const []),
        ),
    ];
  }

  Future<void> _replaceRates(Transaction tx) async {
    final rates = tx.bookingRates;
    if (rates.baseCurrency != ledgerBaseCurrency) {
      throw ArgumentError('Booking base currency differs from ledger.');
    }
    final used = {ledgerBaseCurrency};
    void check(Money amount, Money base) {
      rates.rateFor(amount.currency);
      if (base.currency != ledgerBaseCurrency) {
        throw ArgumentError('Invalid booked amount unit.');
      }
      used.add(amount.currency);
    }

    check(tx.primaryAmount, tx.baseAmount);
    for (final line in tx.lines) {
      check(line.amount, line.baseAmount);
    }
    for (final entry in tx.entries) {
      check(entry.amount, entry.baseAmount);
    }
    await (_database.delete(
      _database.transactionBookingRates,
    )..where((r) => r.transactionId.equals(tx.id))).go();
    await _database.batch(
      (b) => b.insertAll(_database.transactionBookingRates, [
        for (final currency in used)
          TransactionBookingRatesCompanion.insert(
            transactionId: tx.id,
            currencyCode: currency.code,
            rate: rates.rateFor(currency).toString(),
          ),
      ]),
    );
  }

  Future<Map<String, BookingRates>> _loadRates(Set<String> ids) async {
    final rows = await (_database.select(
      _database.transactionBookingRates,
    )..where((r) => r.transactionId.isIn(ids))).get();
    final grouped = <String, Map<Currency, Rational>>{};
    for (final row in rows) {
      (grouped[row.transactionId] ??= {})[Currency.parse(row.currencyCode)] =
          BookingRates.decodeRate(row.rate);
    }
    return {
      for (final id in ids)
        id: BookingRates(
          ledgerBaseCurrency,
          grouped[id] ?? (throw StateError('Missing booking rates for $id')),
        ),
    };
  }
}
