class PickupLocation {
  int? id;
  int itemId;
  String label;
  double lat;
  double lng;
  String createdAt;

  PickupLocation({
    this.id,
    required this.itemId,
    required this.label,
    required this.lat,
    required this.lng,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'item_id': itemId,
      'label': label,
      'lat': lat,
      'lng': lng,
      'created_at': createdAt,
    };
  }

  factory PickupLocation.fromMap(Map<String, dynamic> map) {
    return PickupLocation(
      id: map['id'] as int?,
      itemId: map['item_id'] as int,
      label: map['label'] as String,
      lat: map['lat'] as double,
      lng: map['lng'] as double,
      createdAt: map['created_at'] as String,
    );
  }
}
