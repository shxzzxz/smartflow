import 'package:flutter_test/flutter_test.dart';
import 'package:rational/rational.dart';
import 'package:smartflow/application/shared/financial_data/exchange_rate_app_service.dart';
import 'package:smartflow/application/shared/financial_data/observation.dart';
import 'package:smartflow/domain/shared/financial_data/quote_currency.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import 'package:smartflow/infrastructure/shared/financial_data/local/drift_exchange_quote_store.dart';
import '../../../../helper/test_app_database.dart';

void main() {
  test(
    'pinned reads never adopt; refresh keeps only the latest quote and does not change the backup',
    () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final store = DriftExchangeQuoteStore(db),
          backup = DriftBackupGateway(db);
      final before = await backup.readSnapshot();
      const c = QuoteCurrency.krw;
      final date = DateTime.utc(2026, 12, 1);
      var calls = 0, offline = false;
      final quote = (
        currency: c,
        date: date,
        cnyPerUnit: Rational.fromInt(100, 19871),
        source: DataProvider.safe,
      );
      final service = ExchangeRateAppService(store, (_) async {
        calls++;
        return {
          c: offline
              ? const Observation<ExchangeQuote>.unavailable()
              : Observation.found(quote),
        };
      });
      expect(
        (await service.latestCnyParitiesFrom(
          const QueryTarget.online(DataProvider.yahoo),
          {c},
        ))[c]!.status,
        ObservationStatus.unsupported,
      );
      expect(calls, 0);
      await service.latestCnyParitiesFrom(
        const QueryTarget.online(DataProvider.safe),
        {c},
      );
      expect(
        (await service.latestCnyParitiesFrom(const QueryTarget.local(), {
          c,
        }))[c]!.status,
        ObservationStatus.absent,
      );
      expect(calls, 1);
      await Future.wait([service.refresh(date), service.refresh(date)]);
      await service.refresh(date);
      expect(calls, 2);
      final later = date.add(const Duration(days: 1));
      await store.merge([
        (
          currency: c,
          date: date.subtract(const Duration(days: 1)),
          cnyPerUnit: Rational.one,
          source: DataProvider.safe,
        ),
      ], later);
      offline = true;
      await expectLater(
        service.refresh(later, force: true),
        throwsFormatException,
      );
      final local = (await service.latestCnyParitiesFrom(
        const QueryTarget.local(),
        {c},
      ))[c]!;
      expect(local.value, quote);
      expect(local.readMethod, ReadMethod.local);
      final after = await backup.readSnapshot();
      expect(after.tables, before.tables);
      expect(after.preferences, before.preferences);
    },
  );
}
