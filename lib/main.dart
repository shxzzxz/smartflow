import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/app_error_boundary.dart';
import 'app/bootstrap.dart';
import 'app/ledger_configuration_provider.dart';
import 'infrastructure/database/app_database.dart';
import 'infrastructure/ledger/query/drift_ledger_configuration_query.dart';
import 'app/business_icon_provider.dart';
import 'app/provider.dart';
import 'app/provider_error_observer.dart';
import 'app/user_business_icon_providers.dart';
import 'infrastructure/intake/rules/recognition_rule_catalog_loader.dart';

Future<void> main() async {
  final errorHandler = AppGlobalErrorHandler(
    scaffoldMessengerKey: appScaffoldMessengerKey,
  );

  await runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();
    final logFileSink = await bootstrap();
    errorHandler.install();
    final builtinRecognitionRuleCatalog =
        await const RecognitionRuleCatalogLoader().load(rootBundle);
    final database = AppDatabase();
    final configuration = await DriftLedgerConfigurationQuery(
      database,
    ).read().whenComplete(database.close);
    final container = ProviderContainer(
      observers: [AppProviderErrorObserver()],
      overrides: [
        ledgerConfigurationProvider.overrideWithValue(configuration),
        appLogFileSinkProvider.overrideWithValue(logFileSink),
        builtinRecognitionRuleCatalogProvider.overrideWithValue(
          builtinRecognitionRuleCatalog,
        ),
      ],
    );
    try {
      final iconRegistry = await container
          .read(businessIconRegistryLoaderProvider)
          .load();
      container
          .read(businessIconRegistryProvider.notifier)
          .replace(iconRegistry);
      runApp(
        UncontrolledProviderScope(
          container: container,
          child: SmartFlowApp(scaffoldMessengerKey: appScaffoldMessengerKey),
        ),
      );
    } catch (_) {
      container.dispose();
      rethrow;
    }
  }, errorHandler.handleZoneError);
}
