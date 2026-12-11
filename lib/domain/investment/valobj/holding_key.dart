import 'investment_enum.dart';

typedef HoldingKey = ({
  String platformId,
  String productId,
  HoldingVenue venue,
});

/// Stable identifier derived from the holding's business identity.
/// Length prefixes keep the representation collision-free for arbitrary IDs.
String holdingIdFor(HoldingKey key) =>
    '${key.platformId.runes.length}:${key.platformId}'
    '${key.productId.runes.length}:${key.productId}:${key.venue.name}';
