class Sale {
  int? id;
  int itemId;
  double sellPrice;
  String sellDate;
  String sellPlatform;
  double profit;
  double roi;
  String? buyerNotes;
  String createdAt;

  Sale({
    this.id,
    required this.itemId,
    required this.sellPrice,
    required this.sellDate,
    required this.sellPlatform,
    required this.profit,
    required this.roi,
    this.buyerNotes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'item_id': itemId,
      'sell_price': sellPrice,
      'sell_date': sellDate,
      'sell_platform': sellPlatform,
      'profit': profit,
      'roi': roi,
      'buyer_notes': buyerNotes,
      'created_at': createdAt,
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'] as int?,
      itemId: map['item_id'] as int,
      sellPrice: map['sell_price'] as double,
      sellDate: map['sell_date'] as String,
      sellPlatform: map['sell_platform'] as String,
      profit: map['profit'] as double,
      roi: map['roi'] as double,
      buyerNotes: map['buyer_notes'] as String?,
      createdAt: map['created_at'] as String,
    );
  }
}
