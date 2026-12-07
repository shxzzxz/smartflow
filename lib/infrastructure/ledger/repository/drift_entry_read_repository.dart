import 'package:smartflow/core/money/currency.dart';
import 'package:drift/drift.dart';

import '../mapper/entry_mapper.dart';
import '../../../domain/ledger/entity/entry.dart';
import '../../../application/ledger/ledger_query_port_api.dart';
import '../../database/app_database.dart';

class DriftEntryReadRepository implements EntryReadRepository {
  const DriftEntryReadRepository(this._db, {required this.baseCurrency});

  final Currency baseCurrency;

  final AppDatabase _db;

  @override
  Future<Map<String, List<Entry>>> findByTransactionIds(
    Set<String> transactionIds,
  ) async {
    if (transactionIds.isEmpty) return const {};

    final rows =
        await (_db.select(_db.entries)
              ..where((entry) => entry.transactionId.isIn(transactionIds))
              ..orderBy([(entry) => OrderingTerm.asc(entry.id)]))
            .get();

    final result = <String, List<Entry>>{};
    for (final entryRow in rows) {
      result
          .putIfAbsent(entryRow.transactionId, () => <Entry>[])
          .add(mapEntry(entryRow, baseCurrency: baseCurrency));
    }
    return result;
  }
}
