import '../../../core/error/app_exception.dart';
import '../service/investment_cost.dart';
import '../valobj/holding_key.dart';
import '../valobj/holding_state.dart';
import '../valobj/investment_enum.dart';
import '../valobj/investment_error_code.dart';
import 'investment_activity.dart';
import 'investment_product.dart';

/// Consistency boundary for one platform/product/venue's complete history.
/// Historical mutations replay before changing state; append uses the cache.
class InvestmentHolding {
  InvestmentHolding({
    required this.product,
    required this.key,
    required Iterable<InvestmentActivity> activities,
    HoldingState? state,
  }) : _activities = List.unmodifiable(
         activities.toList()..sort(InvestmentCost.compare),
       ),
       _state = state ?? HoldingState(key) {
    if (state == null && _activities.isNotEmpty) {
      _state = _cost.replay(product, key, _activities).holding;
    }
  }

  final InvestmentProduct product;
  final HoldingKey key;
  List<InvestmentActivity> _activities;
  HoldingState _state;
  final Map<String, InvestmentActivity> _changed = {};
  final Set<String> _deleted = {};
  static const _cost = InvestmentCost();

  List<InvestmentActivity> get activities => _activities;
  HoldingState get state => _state;
  List<InvestmentActivity> get changedActivities =>
      List.unmodifiable(_changed.values);
  Set<String> get deletedActivityIds => Set.unmodifiable(_deleted);

  void setArchived(bool value) {
    _state = HoldingState(
      key,
      quantity: _state.quantity,
      cost: _state.cost,
      archived: value,
    );
  }

  InvestmentActivity record(InvestmentActivity input) => _record(input);

  InvestmentActivity revise(InvestmentActivity input) =>
      _record(input, revise: true);

  InvestmentActivity _record(InvestmentActivity input, {bool revise = false}) {
    if (_state.archived) {
      throw BusinessException(InvestmentErrorCode.unavailable);
    }
    final activity = input.atRecordedTime();
    if (activity.key != key || product.id != key.productId) invalidInvestment();
    _cost.validate(product, activity);
    final previous = _activities.where((a) => a.id == activity.id).firstOrNull;
    if (!revise && previous != null) {
      if (previous.sameFacts(activity)) return previous;
      throw BusinessException(InvestmentErrorCode.conflict);
    }
    if (revise) {
      activity.ensureRevisionOf(previous);
      if (previous!.sameFacts(activity)) return previous;
    }
    final append =
        previous == null &&
        _activities.isNotEmpty &&
        InvestmentCost.compare(_activities.last, activity) < 0 &&
        activity.kind != InvestmentActivityKind.opening;
    if (append) {
      final result = _cost.apply(_state, activity);
      final calculated = activity.withResult(carriedCost: result.carriedCost);
      _state = result.holding;
      _activities = List.unmodifiable([..._activities, calculated]);
      _changed[calculated.id] = calculated;
    } else {
      _replay([
        for (final a in _activities)
          if (a.id != activity.id) a,
        activity,
      ], editedId: activity.id);
    }
    _deleted.remove(activity.id);
    return _activities.firstWhere((a) => a.id == activity.id);
  }

  void remove(String id) {
    if (_state.archived) {
      throw BusinessException(InvestmentErrorCode.unavailable);
    }
    final activity = _activities.where((a) => a.id == id).firstOrNull;
    if (activity == null) throw BusinessException(InvestmentErrorCode.conflict);
    activity.ensureDeletable();
    _replay(_activities.where((a) => a.id != id));
    _changed.remove(id);
    _deleted.add(id);
  }

  void _replay(Iterable<InvestmentActivity> facts, {String? editedId}) {
    final result = _cost.replay(product, key, facts);
    final previous = {for (final a in _activities) a.id: a};
    final changed = <String, InvestmentActivity>{};
    final activities = <InvestmentActivity>[];
    for (final calculated in result.activities) {
      final old = previous[calculated.id];
      final isEdited = calculated.id == editedId;
      final costChanged = old?.carriedCost != calculated.carriedCost;
      if (isEdited || costChanged) changed[calculated.id] = calculated;
      activities.add(calculated);
    }
    _state = result.holding;
    _activities = List.unmodifiable(activities);
    _changed.addAll(changed);
  }
}
