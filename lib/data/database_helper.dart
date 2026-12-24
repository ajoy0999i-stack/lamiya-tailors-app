import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../core/bn_format.dart';
import '../core/constants.dart';
import '../models/order_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  static const String _dbName = 'lamiya_tailors.db';
  static const int _dbVersion = 1;
  static const String _ordersTable = 'orders';
  static const String _metaTable = 'meta';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    return openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_ordersTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            challan_no INTEGER NOT NULL UNIQUE,
            customer_name TEXT NOT NULL,
            customer_phone TEXT NOT NULL,
            normalized_phone TEXT NOT NULL,
            order_date TEXT NOT NULL,
            delivery_date TEXT NOT NULL,
            items_json TEXT NOT NULL,
            measurements_json TEXT NOT NULL,
            total_amount REAL NOT NULL,
            advance_amount REAL NOT NULL,
            due_amount REAL NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending',
            note TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('CREATE INDEX idx_orders_phone ON $_ordersTable(normalized_phone)');
        await db.execute('CREATE INDEX idx_orders_name ON $_ordersTable(customer_name)');
        await db.execute('CREATE INDEX idx_orders_challan ON $_ordersTable(challan_no)');
        await db.execute('CREATE INDEX idx_orders_status ON $_ordersTable(status)');
        await db.execute('CREATE INDEX idx_orders_delivery ON $_ordersTable(delivery_date)');

        await db.execute('''
          CREATE TABLE $_metaTable (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');

        await db.insert(_metaTable, {
          'key': 'next_challan_no',
          'value': ShopInfo.defaultStartingChallan.toString(),
        });
      },
    );
  }

  Future<int> getNextChallanPreview() async {
    final db = await database;
    final rows = await db.query(
      _metaTable,
      where: 'key = ?',
      whereArgs: ['next_challan_no'],
      limit: 1,
    );
    int metaNext = ShopInfo.defaultStartingChallan;
    if (rows.isNotEmpty) {
      metaNext = int.tryParse(rows.first['value'] as String? ?? '') ?? ShopInfo.defaultStartingChallan;
    }
    final maxResult = await db.rawQuery('SELECT MAX(challan_no) AS max_no FROM $_ordersTable');
    final maxNo = (maxResult.first['max_no'] as num?)?.toInt() ?? (ShopInfo.defaultStartingChallan - 1);
    return metaNext > maxNo ? metaNext : (maxNo + 1);
  }

  Future<void> setStartingChallanNo(int startNo) async {
    final db = await database;
    final maxResult = await db.rawQuery('SELECT MAX(challan_no) AS max_no FROM $_ordersTable');
    final maxNo = (maxResult.first['max_no'] as num?)?.toInt() ?? 0;
    final safeNo = startNo > maxNo ? startNo : (maxNo + 1);
    await db.insert(
      _metaTable,
      {'key': 'next_challan_no', 'value': safeNo.toString()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Inserts a new order and atomically assigns the next auto-incrementing Challan No.
  Future<OrderRecord> insertOrder(OrderRecord draft) async {
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        _metaTable,
        where: 'key = ?',
        whereArgs: ['next_challan_no'],
        limit: 1,
      );
      int metaNext = ShopInfo.defaultStartingChallan;
      if (rows.isNotEmpty) {
        metaNext = int.tryParse(rows.first['value'] as String? ?? '') ?? ShopInfo.defaultStartingChallan;
      }
      final maxResult = await txn.rawQuery('SELECT MAX(challan_no) AS max_no FROM $_ordersTable');
      final maxNo = (maxResult.first['max_no'] as num?)?.toInt() ?? (ShopInfo.defaultStartingChallan - 1);
      final assignedChallan = metaNext > maxNo ? metaNext : (maxNo + 1);

      final toSave = draft.copyWith(
        challanNo: assignedChallan,
        normalizedPhone: BnFormat.normalizePhone(draft.customerPhone),
        dueAmount: (draft.totalAmount - draft.advanceAmount).clamp(0, double.infinity),
      );

      final id = await txn.insert(_ordersTable, toSave.toDbMap());

      await txn.insert(
        _metaTable,
        {'key': 'next_challan_no', 'value': (assignedChallan + 1).toString()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      return toSave.copyWith(id: id);
    });
  }

  Future<void> updateOrderStatus(int id, OrderStatus status) async {
    final db = await database;
    await db.update(
      _ordersTable,
      {'status': status.key},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<OrderRecord> updatePayment(OrderRecord order, double newAdvanceAmount) async {
    final db = await database;
    final safeAdvance = newAdvanceAmount.clamp(0.0, order.totalAmount);
    final newDue = (order.totalAmount - safeAdvance).clamp(0.0, order.totalAmount);
    await db.update(
      _ordersTable,
      {
        'advance_amount': safeAdvance,
        'due_amount': newDue,
      },
      where: 'id = ?',
      whereArgs: [order.id],
    );
    return order.copyWith(advanceAmount: safeAdvance, dueAmount: newDue);
  }

  Future<void> deleteOrder(int id) async {
    final db = await database;
    await db.delete(_ordersTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<OrderRecord?> getOrderById(int id) async {
    final db = await database;
    final rows = await db.query(
      _ordersTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return OrderRecord.fromDbMap(rows.first);
  }

  Future<List<OrderRecord>> getRecentOrders({int limit = 6}) async {
    final db = await database;
    final rows = await db.query(
      _ordersTable,
      orderBy: 'challan_no DESC',
      limit: limit,
    );
    return rows.map(OrderRecord.fromDbMap).toList();
  }

  Future<List<OrderRecord>> searchOrders({
    String query = '',
    String filter = 'all', // all, pending, ready, delivered, due, today_delivery
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final args = <Object?>[];

    final trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      final enQuery = BnFormat.toEnglishDigits(trimmed).trim();
      final phoneDigits = BnFormat.normalizePhone(trimmed);
      final orParts = <String>[
        'customer_name LIKE ?',
        'CAST(challan_no AS TEXT) LIKE ?',
      ];
      args.add('%$trimmed%');
      args.add('%$enQuery%');
      if (phoneDigits.isNotEmpty) {
        orParts.add('normalized_phone LIKE ?');
        args.add('%$phoneDigits%');
      }
      whereClauses.add('(${orParts.join(' OR ')})');
    }

    if (filter == 'pending' || filter == 'ready' || filter == 'delivered') {
      whereClauses.add('status = ?');
      args.add(filter);
    } else if (filter == 'due') {
      whereClauses.add('due_amount > 0');
    } else if (filter == 'today_delivery') {
      final todayKey = BnFormat.dateKey(DateTime.now());
      whereClauses.add('substr(delivery_date, 1, 10) = ?');
      args.add(todayKey);
    }

    final rows = await db.query(
      _ordersTable,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'challan_no DESC',
    );
    return rows.map(OrderRecord.fromDbMap).toList();
  }

  /// Finds the latest order for a phone number to autofill name & reuse measurements
  Future<OrderRecord?> findLatestByPhone(String phone) async {
    final normalized = BnFormat.normalizePhone(phone);
    if (normalized.length < 6) return null;
    final db = await database;
    final rows = await db.query(
      _ordersTable,
      where: 'normalized_phone = ? OR normalized_phone LIKE ?',
      whereArgs: [normalized, '%$normalized'],
      orderBy: 'challan_no DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return OrderRecord.fromDbMap(rows.first);
  }

  Future<ShopStats> getStats() async {
    final db = await database;
    final rows = await db.query(_ordersTable);
    final now = DateTime.now();
    final todayKey = BnFormat.dateKey(now);

    int totalOrders = rows.length;
    int todayOrders = 0;
    int pendingDeliveries = 0;
    int todayDeliveries = 0;
    double totalSales = 0;
    double totalCollected = 0;
    double totalDue = 0;
    double todaySales = 0;

    for (final row in rows) {
      final total = (row['total_amount'] as num?)?.toDouble() ?? 0;
      final adv = (row['advance_amount'] as num?)?.toDouble() ?? 0;
      final due = (row['due_amount'] as num?)?.toDouble() ?? 0;
      final status = row['status'] as String? ?? 'pending';
      final orderDateStr = (row['order_date'] as String? ?? '');
      final delDateStr = (row['delivery_date'] as String? ?? '');

      totalSales += total;
      totalCollected += adv;
      totalDue += due;

      if (status != 'delivered') {
        pendingDeliveries++;
        if (delDateStr.startsWith(todayKey)) {
          todayDeliveries++;
        }
      }
      if (orderDateStr.startsWith(todayKey)) {
        todayOrders++;
        todaySales += total;
      }
    }

    return ShopStats(
      totalOrders: totalOrders,
      todayOrders: todayOrders,
      pendingDeliveries: pendingDeliveries,
      todayDeliveries: todayDeliveries,
      totalSales: totalSales,
      totalCollected: totalCollected,
      totalDue: totalDue,
      todaySales: todaySales,
    );
  }

  /// Writes all local orders to a JSON backup file and returns it for sharing/saving.
  Future<File> exportBackupJson() async {
    final db = await database;
    final rows = await db.query(_ordersTable, orderBy: 'challan_no ASC');
    final nextChallan = await getNextChallanPreview();
    final payload = {
      'shop': ShopInfo.name,
      'phone': ShopInfo.phone,
      'exported_at': DateTime.now().toIso8601String(),
      'next_challan_no': nextChallan,
      'total_orders': rows.length,
      'orders': rows,
    };
    final dir = await getTemporaryDirectory();
    final dateTag = BnFormat.dateKey(DateTime.now());
    final file = File(p.join(dir.path, 'lamiya_tailors_backup_$dateTag.json'));
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
    return file;
  }
}
