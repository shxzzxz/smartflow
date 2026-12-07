import 'package:smartflow/app/ledger_configuration_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/financial_data_providers.dart';
import '../../../application/shared/financial_data/exchange_rate_app_service.dart';
import '../../../application/shared/financial_data/cross_rate.dart';
import '../../../core/money/currency.dart';

final bookingQuotesProvider = StreamProvider.autoDispose<ExchangeQuoteSnapshot>(
  (ref) => ref.watch(exchangeRateAppServiceProvider).watchLocal(),
);

final refundQuoteProvider = FutureProvider.autoDispose
    .family<CrossRate?, Currency>((ref, unit) {
      final base = ref.watch(ledgerBaseCurrencyProvider);
      if (unit == base) {
        return referenceRate(
          original: unit,
          base: base,
          asOf: DateTime.now(),
          quotes: const {},
        );
      }
      return ref
          .watch(exchangeRateAppServiceProvider)
          .currentBookingQuote(unit, base);
    });
