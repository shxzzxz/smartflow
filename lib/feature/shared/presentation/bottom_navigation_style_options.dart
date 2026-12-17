import '../../../application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/design_system.dart';

const bottomNavigationStyleOptions =
    <AppChoiceChipOption<BottomNavigationStyle>>[
      AppChoiceChipOption(value: BottomNavigationStyle.classic, label: '经典'),
      AppChoiceChipOption(
        value: BottomNavigationStyle.frostedGlass,
        label: '玻璃',
      ),
    ];
