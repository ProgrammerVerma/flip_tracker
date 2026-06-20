class Item {
  int? id;
  String name;
  int categoryId;
  double buyPrice;
  String buyDate;
  String buyPlatform;
  String? photoPath;
  double? pickupLat;
  double? pickupLng;
  String? notes;
  String status;
  String createdAt;

  Item({
    this.id,
    required this.name,
    required this.categoryId,
    required this.buyPrice,
    required this.buyDate,
    required this.buyPlatform,
    this.photoPath,
    this.pickupLat,
    this.pickupLng,
    this.notes,
    this.status = 'active',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category_id': categoryId,
      'buy_price': buyPrice,
      'buy_date': buyDate,
      'buy_platform': buyPlatform,
      'photo_path': photoPath,
      'pickup_lat': pickupLat,
      'pickup_lng': pickupLng,
      'notes': notes,
      'status': status,
      'created_at': createdAt,
    };
  }

  factory Item.fromMap(Map<String, dynamic> map) {
    return Item(
      id: map['id'] as int?,
      name: map['name'] as String,
      categoryId: map['category_id'] as int,
      buyPrice: map['buy_price'] as double,
      buyDate: map['buy_date'] as String,
      buyPlatform: map['buy_platform'] as String,
      photoPath: map['photo_path'] as String?,
      pickupLat: map['pickup_lat'] as double?,
      pickupLng: map['pickup_lng'] as double?,
      notes: map['notes'] as String?,
      status: map['status'] as String,
      createdAt: map['created_at'] as String,
    );
  }
}
