import 'package:drift/drift.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../domain/credit/entity/bill.dart';
import '../../../domain/credit/port/bill_repository.dart';
import '../../../domain/credit/valobj/bill_enums.dart';
import '../../../domain/credit/valobj/bill_period.dart';
import '../../database/app_database.dart';

class DriftBillRepository implements BillRepository {
  DriftBillRepository(this._database);

  final AppDatabase _database;

  @override
  Future<Bill?> findBill(String billId) async {
    final row = await (_database.select(
      _database.bills,
    )..where((bill) => bill.id.equals(billId))).getSingleOrNull();
    if (row == null) return null;
    final items = await _listItems({row.id});
    return _mapBill(
      row,
      items[row.id] ?? const [],
      await _currencyForAccount(row.accountId),
    );
  }

  @override
  Future<Bill?> findByAccountAndPeriod(
    String accountId,
    BillPeriod period,
  ) async {
    final row =
        await (_database.select(_database.bills)..where(
              (bill) =>
                  bill.accountId.equals(accountId) &
                  bill.period.equals(period.toInt()),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    final items = await _listItems({row.id});
    return _mapBill(
      row,
      items[row.id] ?? const [],
      await _currencyForAccount(row.accountId),
    );
  }

  @override
  Future<List<Bill>> listBillsByAccount(String accountId) async {
    final rows =
        await (_database.select(_database.bills)
              ..where((bill) => bill.accountId.equals(accountId))
              ..orderBy([
                (bill) => OrderingTerm.desc(bill.period),
                (bill) => OrderingTerm.desc(bill.createdAt),
              ]))
            .get();
    if (rows.isEmpty) return [];
    final items = await _listItems(rows.map((row) => row.id).toSet());
    final currency = await _currencyForAccount(accountId);
    return [
      for (final row in rows)
        _mapBill(row, items[row.id] ?? const [], currency),
    ];
  }

  @override
  Future<Bill> saveBill(Bill bill) async {
    final now = DateTime.now();
    await _database
        .into(_database.bills)
        .insert(_billCompanion(bill, now), mode: InsertMode.insertOrIgnore);
    return (await findByAccountAndPeriod(bill.accountId, bill.period))!;
  }

  @override
  Future<void> updateBill(Bill bill) async {
    await (_database.update(
      _database.bills,
    )..where((row) => row.id.equals(bill.id))).write(
      BillsCompanion(
        status: Value(bill.status),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> replaceBillItems(String billId, List<BillItem> items) async {
    final now = DateTime.now();
    await (_database.delete(
      _database.billItems,
    )..where((item) => item.billId.equals(billId))).go();
    await _database.batch((batch) {
      for (final item in items) {
        batch.insert(_database.billItems, _itemCompanion(item, now));
      }
    });
  }

  @override
  Future<void> deleteBill(String billId) async {
    await _database.transaction(() async {
      await (_database.delete(
        _database.billItems,
      )..where((item) => item.billId.equals(billId))).go();
      await (_database.delete(
        _database.bills,
      )..where((bill) => bill.id.equals(billId))).go();
    });
  }

  @override
  Future<bool> hasUnsettledItems(String accountId) async {
    final countExpr = _database.billItems.id.count();
    final row =
        await (_database.selectOnly(_database.billItems).join([
                innerJoin(
                  _database.bills,
                  _database.bills.id.equalsExp(_database.billItems.billId),
                ),
              ])
              ..addColumns([countExpr])
              ..where(_database.bills.accountId.equals(accountId))
              ..where(
                _database.billItems.status.isInValues({
                  BillItemStatus.pending,
                  BillItemStatus.partiallyPaid,
                }),
              ))
            .getSingle();
    return (row.read(countExpr) ?? 0) > 0;
  }

  Future<Map<String, List<BillItem>>> _listItems(Set<String> billIds) async {
    if (billIds.isEmpty) return const {};
    final rows =
        await (_database.select(_database.billItems)
              ..where((item) => item.billId.isIn(billIds))
              ..orderBy([
                (item) => OrderingTerm.asc(item.repaymentDate),
                (item) => OrderingTerm.asc(item.itemType),
                (item) => OrderingTerm.asc(item.id),
              ]))
            .get();
    final bills = await (_database.select(
      _database.bills,
    )..where((bill) => bill.id.isIn(billIds))).get();
    final currencyByBillId = <String, Currency>{};
    for (final bill in bills) {
      currencyByBillId[bill.id] = await _currencyForAccount(bill.accountId);
    }
    final result = <String, List<BillItem>>{};
    for (final row in rows) {
      result
          .putIfAbsent(row.billId, () => <BillItem>[])
          .add(
            _mapItem(
              row,
              currencyByBillId[row.billId] ??
                  (throw StateError(
                    'Missing currency source bill: ${row.billId}',
                  )),
            ),
          );
    }
    return result;
  }

  BillsCompanion _billCompanion(Bill bill, DateTime now) {
    return BillsCompanion.insert(
      id: bill.id,
      accountId: bill.accountId,
      period: bill.period.toInt(),
      status: bill.status,
      createdAt: Value(now),
      updatedAt: Value(now),
    );
  }

  BillItemsCompanion _itemCompanion(BillItem item, DateTime now) {
    return BillItemsCompanion.insert(
      id: item.id,
      billId: item.billId,
      itemType: item.itemType,
      billingState: Value(item.billingState),
      contractId: Value(item.contractId),
      scheduleId: Value(item.scheduleId),
      startInclusive: Value(item.startInclusive),
      endInclusive: Value(item.endInclusive),
      repaymentDate: item.repaymentDate,
      expectedPrincipalMinor: item.expectedPrincipal.minorUnits,
      expectedInterestMinor: item.expectedInterest.minorUnits,
      expectedFeeMinor: item.expectedFee.minorUnits,
      status: item.status,
      createdAt: Value(item.createdAt ?? now),
      updatedAt: Value(now),
    );
  }

  Bill _mapBill(BillRow row, List<BillItem> items, Currency currency) {
    final period = BillPeriod.fromInt(row.period);
    return Bill(
      id: row.id,
      accountId: row.accountId,
      period: period,
      status: row.status,
      items: List.unmodifiable(items),
      currency: currency,
      createdAt: row.createdAt,
    );
  }

  BillItem _mapItem(BillItemRow row, Currency currency) {
    return BillItem(
      id: row.id,
      billId: row.billId,
      itemType: row.itemType,
      billingState: row.billingState,
      contractId: row.contractId,
      scheduleId: row.scheduleId,
      startInclusive: row.startInclusive,
      endInclusive: row.endInclusive,
      repaymentDate: row.repaymentDate,
      expectedPrincipal: Money(
        minorUnits: row.expectedPrincipalMinor,
        currency: currency,
      ),
      expectedInterest: Money(
        minorUnits: row.expectedInterestMinor,
        currency: currency,
      ),
      expectedFee: Money(minorUnits: row.expectedFeeMinor, currency: currency),
      status: row.status,
      createdAt: row.createdAt,
    );
  }

  Future<Currency> _currencyForAccount(String accountId) async {
    final row = await (_database.select(
      _database.accounts,
    )..where((account) => account.id.equals(accountId))).getSingleOrNull();
    if (row == null) {
      throw StateError('Missing currency source account: $accountId');
    }
    return Currency.parse(row.currencyCode);
  }
}
