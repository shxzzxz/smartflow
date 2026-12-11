import 'holding_key.dart';

class HoldingState {
  const HoldingState(
    this.key, {
    this.quantity = 0,
    this.cost = 0,
    this.archived = false,
  });
  final HoldingKey key;
  final int quantity;
  final int cost;
  final bool archived;
  String get id => holdingIdFor(key);
}
