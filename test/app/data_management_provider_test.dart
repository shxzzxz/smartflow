import '../helper/ledger_configuration_override.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';

import '../helper/test_app_database.dart';

void main() {
  test(
    'data refresh recreates backup and icon bindings with the database',
    () async {
      final container = ProviderContainer(
        overrides: [
          testLedgerConfigurationOverride(),
          testAppDatabaseOverride(),
        ],
      );
      addTearDown(container.dispose);
      final icons = container.read(userBusinessIconStoreProvider);
      final backup = container.read(backupServiceProvider);
      final automatic = container.read(automaticBackupServiceProvider);
      final coordinator = container.read(automaticBackupCoordinatorProvider);

      container.read(appDataRefreshProvider).refresh();
      await container.pump();

      expect(container.read(userBusinessIconStoreProvider), isNot(same(icons)));
      expect(container.read(backupServiceProvider), isNot(same(backup)));
      expect(
        container.read(automaticBackupServiceProvider),
        isNot(same(automatic)),
      );
      expect(
        container.read(automaticBackupCoordinatorProvider),
        same(coordinator),
      );
    },
  );
}
