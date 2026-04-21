class AssetEventCollection {
  AssetEventCollection({
    required this.dateTime,
    required this.assetEvents,
  });
  final DateTime dateTime;
  final List<AssetEvent> assetEvents;
}

class AssetEvent {
  AssetEvent({
    required this.type,
    required this.description,
    required this.link,
  });
  final AssetEventType type;
  final String description;
  final String link;
}

enum AssetEventType {
  ernings,
  dividends,
  split,
  notice,
}
