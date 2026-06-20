import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/item.dart';
import '../models/sale.dart';
import '../models/pickup_location.dart';
import '../models/category.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('flip_tracker.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        buy_price REAL NOT NULL,
        buy_date TEXT NOT NULL,
        buy_platform TEXT NOT NULL,
        photo_path TEXT,
        pickup_lat REAL,
        pickup_lng REAL,
        notes TEXT,
        status TEXT NOT NULL DEFAULT 'active',
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id INTEGER NOT NULL,
        sell_price REAL NOT NULL,
        sell_date TEXT NOT NULL,
        sell_platform TEXT NOT NULL,
        profit REAL NOT NULL,
        roi REAL NOT NULL,
        buyer_notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (item_id) REFERENCES items(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE pickup_locations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id INTEGER NOT NULL,
        label TEXT NOT NULL,
        lat REAL NOT NULL,
        lng REAL NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (item_id) REFERENCES items(id)
      )
    ''');

    // Seed categories
    final categoryNames = [
      'Bicycles',
      'Power Tools',
      'Gaming',
      'Gym Equipment',
      'Electronics',
      'Furniture',
      'Clothing',
      'Other',
    ];
    for (String name in categoryNames) {
      await db.insert('categories', {'name': name, 'icon': '📦'});
    }
  }

  // ─── ITEM METHODS ───────────────────────────────────────────────────────────

  Future<int> insertItem(Item item) async {
    final db = await database;
    return await db.insert('items', item.toMap());
  }

  Future<List<Item>> getAllItems() async {
    final db = await database;
    final maps = await db.query('items', orderBy: 'created_at DESC');
    return maps.map((m) => Item.fromMap(m)).toList();
  }

  Future<List<Item>> getItemsByStatus(String status) async {
    final db = await database;
    final maps = await db.query(
      'items',
      where: 'status = ?',
      whereArgs: [status],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => Item.fromMap(m)).toList();
  }

  Future<Item?> getItemById(int id) async {
    final db = await database;
    final maps = await db.query('items', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Item.fromMap(maps.first);
  }

  Future<int> updateItem(Item item) async {
    final db = await database;
    return await db.update(
      'items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteItem(int id) async {
    final db = await database;
    return await db.delete('items', where: 'id = ?', whereArgs: [id]);
  }

  // ─── SALE METHODS ───────────────────────────────────────────────────────────

  Future<int> insertSale(Sale sale) async {
    final db = await database;
    return await db.insert('sales', sale.toMap());
  }

  Future<List<Sale>> getAllSales() async {
    final db = await database;
    final maps = await db.query('sales', orderBy: 'created_at DESC');
    return maps.map((m) => Sale.fromMap(m)).toList();
  }

  Future<Sale?> getSaleByItemId(int itemId) async {
    final db = await database;
    final maps = await db.query(
      'sales',
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
    if (maps.isEmpty) return null;
    return Sale.fromMap(maps.first);
  }

  Future<int> updateSale(Sale sale) async {
    final db = await database;
    return await db.update(
      'sales',
      sale.toMap(),
      where: 'id = ?',
      whereArgs: [sale.id],
    );
  }

  Future<int> deleteSale(int id) async {
    final db = await database;
    return await db.delete('sales', where: 'id = ?', whereArgs: [id]);
  }

  // ─── PICKUP LOCATION METHODS ─────────────────────────────────────────────────

  Future<int> insertPickupLocation(PickupLocation loc) async {
    final db = await database;
    return await db.insert('pickup_locations', loc.toMap());
  }

  Future<List<PickupLocation>> getAllPickupLocations() async {
    final db = await database;
    final maps = await db.query('pickup_locations');
    return maps.map((m) => PickupLocation.fromMap(m)).toList();
  }

  Future<PickupLocation?> getPickupLocationByItemId(int itemId) async {
    final db = await database;
    final maps = await db.query(
      'pickup_locations',
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
    if (maps.isEmpty) return null;
    return PickupLocation.fromMap(maps.first);
  }

  Future<int> updatePickupLocation(PickupLocation loc) async {
    final db = await database;
    return await db.update(
      'pickup_locations',
      loc.toMap(),
      where: 'id = ?',
      whereArgs: [loc.id],
    );
  }

  Future<int> deletePickupLocation(int id) async {
    final db = await database;
    return await db.delete(
      'pickup_locations',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ─── CATEGORY METHODS ────────────────────────────────────────────────────────

  Future<List<Category>> getAllCategories() async {
    final db = await database;
    final maps = await db.query('categories', orderBy: 'name ASC');
    return maps.map((m) => Category.fromMap(m)).toList();
  }

  Future<Category?> getCategoryById(int id) async {
    final db = await database;
    final maps = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Category.fromMap(maps.first);
  }
}
