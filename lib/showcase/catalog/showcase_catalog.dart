import 'showcase_example.dart';
export 'showcase_example.dart';
export 'showcase_categories.dart';
import '../example/foundation/foundation_examples.dart';
import '../example/controls/display/display_examples.dart';
import '../example/controls/surface/surface_examples.dart';
import '../example/controls/action/action_examples.dart';
import '../example/controls/chart/chart_examples.dart';
import '../example/overlay_feedback/overlay/overlay_examples.dart';
import '../example/overlay_feedback/menu/menu_examples.dart';
import '../example/overlay_feedback/feedback/feedback_examples.dart';
import '../example/input/selection/selection_examples.dart';
import '../example/input/form/form_examples.dart';
import '../example/input/form_row/form_row_examples.dart';
import '../example/input/picker/picker_examples.dart';
import '../example/page_structure/layout/layout_examples.dart';
import '../example/page_structure/navigation/navigation_examples.dart';
import '../example/page_structure/list/list_examples.dart';
import '../example/page_structure/settings/settings_examples.dart';
import '../example/business/finance/finance_examples.dart';
import '../example/business/transaction/transaction_examples.dart';
import '../example/business/identity/identity_examples.dart';
import '../example/business/object_picker/object_picker_examples.dart';
import '../example/business/analytics/analytics_examples.dart';
import '../example/feature/credit/credit_examples.dart';
import '../example/feature/insurance/insurance_examples.dart';

final showcaseExamples = <ShowcaseExample>[
  ...foundationExamples,
  ...displayExamples,
  ...surfacesExamples,
  ...actionsExamples,
  ...chartsExamples,
  ...overlayExamples,
  ...menusExamples,
  ...feedbackExamples,
  ...selectionExamples,
  ...formsExamples,
  ...formRowsExamples,
  ...pickersExamples,
  ...layoutExamples,
  ...navigationExamples,
  ...listsExamples,
  ...settingsExamples,
  ...financeExamples,
  ...transactionsExamples,
  ...identityExamples,
  ...objectPickersExamples,
  ...analyticsExamples,
  ...creditExamples,
  ...insuranceExamples,
];
