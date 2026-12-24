import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';

enum OrderStatus {
  pending('pending', 'চলমান', AppColors.statusPending, AppColors.statusPendingBg),
  ready('ready', 'রেডি', AppColors.statusReady, AppColors.statusReadyBg),
  delivered('delivered', 'ডেলিভারি', AppColors.statusDelivered, AppColors.statusDeliveredBg);

  final String key;
  final String label;
  final Color color;
  final Color bgColor;

  const OrderStatus(this.key, this.label, this.color, this.bgColor);

  static OrderStatus fromKey(String? key) {
    return OrderStatus.values.firstWhere(
      (s) => s.key == key,
      orElse: () => OrderStatus.pending,
    );
  }
}

class OrderItem {
  final String presetId;
  final String title;
  final String category; // 'tailoring' or 'retail'
  final double unitPrice;
  final double quantity;
  final String unitLabel;
  final double step;

  const OrderItem({
    required this.presetId,
    required this.title,
    required this.category,
    required this.unitPrice,
    required this.quantity,
    required this.unitLabel,
    this.step = 1.0,
  });

  double get lineTotal => unitPrice * quantity;

  OrderItem copyWith({
    double? unitPrice,
    double? quantity,
    String? title,
  }) {
    return OrderItem(
      presetId: presetId,
      title: title ?? this.title,
      category: category,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      unitLabel: unitLabel,
      step: step,
    );
  }

  Map<String, dynamic> toMap() => {
        'presetId': presetId,
        'title': title,
        'category': category,
        'unitPrice': unitPrice,
        'quantity': quantity,
        'unitLabel': unitLabel,
        'step': step,
      };

  factory OrderItem.fromMap(Map<String, dynamic> map) => OrderItem(
        presetId: map['presetId'] as String? ?? 'custom',
        title: map['title'] as String? ?? '',
        category: map['category'] as String? ?? 'tailoring',
        unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0,
        quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
        unitLabel: map['unitLabel'] as String? ?? 'টি',
        step: (map['step'] as num?)?.toDouble() ?? 1.0,
      );
}

class GarmentMeasurement {
  final String garmentId; // jama, blouse, salwar, petticoat, burka
  final Map<String, double> values; // fieldKey -> inches
  final List<String> styleTags;
  final String note;

  const GarmentMeasurement({
    required this.garmentId,
    this.values = const {},
    this.styleTags = const [],
    this.note = '',
  });

  bool get isEmpty => values.isEmpty && styleTags.isEmpty && note.trim().isEmpty;

  GarmentMeasurement copyWith({
    Map<String, double>? values,
    List<String>? styleTags,
    String? note,
  }) {
    return GarmentMeasurement(
      garmentId: garmentId,
      values: values ?? Map<String, double>.from(this.values),
      styleTags: styleTags ?? List<String>.from(this.styleTags),
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toMap() => {
        'garmentId': garmentId,
        'values': values,
        'styleTags': styleTags,
        'note': note,
      };

  factory GarmentMeasurement.fromMap(Map<String, dynamic> map) {
    final rawValues = (map['values'] as Map?) ?? {};
    final parsedValues = <String, double>{};
    rawValues.forEach((k, v) {
      if (v is num) parsedValues[k.toString()] = v.toDouble();
    });
    final rawTags = (map['styleTags'] as List?) ?? [];
    return GarmentMeasurement(
      garmentId: map['garmentId'] as String? ?? 'jama',
      values: parsedValues,
      styleTags: rawTags.map((e) => e.toString()).toList(),
      note: map['note'] as String? ?? '',
    );
  }
}

class OrderRecord {
  final int? id;
  final int challanNo;
  final String customerName;
  final String customerPhone;
  final String normalizedPhone;
  final DateTime orderDate;
  final DateTime deliveryDate;
  final List<OrderItem> items;
  final Map<String, GarmentMeasurement> measurements;
  final double totalAmount;
  final double advanceAmount;
  final double dueAmount;
  final OrderStatus status;
  final String note;
  final DateTime createdAt;

  const OrderRecord({
    this.id,
    required this.challanNo,
    required this.customerName,
    required this.customerPhone,
    required this.normalizedPhone,
    required this.orderDate,
    required this.deliveryDate,
    required this.items,
    required this.measurements,
    required this.totalAmount,
    required this.advanceAmount,
    required this.dueAmount,
    this.status = OrderStatus.pending,
    this.note = '',
    required this.createdAt,
  });

  bool get isPaid => dueAmount <= 0;
  bool get hasMeasurements => measurements.values.any((m) => !m.isEmpty);

  OrderRecord copyWith({
    int? id,
    int? challanNo,
    String? customerName,
    String? customerPhone,
    String? normalizedPhone,
    DateTime? orderDate,
    DateTime? deliveryDate,
    List<OrderItem>? items,
    Map<String, GarmentMeasurement>? measurements,
    double? totalAmount,
    double? advanceAmount,
    double? dueAmount,
    OrderStatus? status,
    String? note,
    DateTime? createdAt,
  }) {
    return OrderRecord(
      id: id ?? this.id,
      challanNo: challanNo ?? this.challanNo,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      normalizedPhone: normalizedPhone ?? this.normalizedPhone,
      orderDate: orderDate ?? this.orderDate,
      deliveryDate: deliveryDate ?? this.deliveryDate,
      items: items ?? this.items,
      measurements: measurements ?? this.measurements,
      totalAmount: totalAmount ?? this.totalAmount,
      advanceAmount: advanceAmount ?? this.advanceAmount,
      dueAmount: dueAmount ?? this.dueAmount,
      status: status ?? this.status,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toDbMap() {
    final measMap = <String, dynamic>{};
    measurements.forEach((k, v) {
      if (!v.isEmpty) measMap[k] = v.toMap();
    });
    return {
      if (id != null) 'id': id,
      'challan_no': challanNo,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'normalized_phone': normalizedPhone,
      'order_date': orderDate.toIso8601String(),
      'delivery_date': deliveryDate.toIso8601String(),
      'items_json': jsonEncode(items.map((e) => e.toMap()).toList()),
      'measurements_json': jsonEncode(measMap),
      'total_amount': totalAmount,
      'advance_amount': advanceAmount,
      'due_amount': dueAmount,
      'status': status.key,
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory OrderRecord.fromDbMap(Map<String, dynamic> map) {
    final itemsList = (jsonDecode(map['items_json'] as String? ?? '[]') as List)
        .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    final rawMeas = jsonDecode(map['measurements_json'] as String? ?? '{}') as Map;
    final parsedMeas = <String, GarmentMeasurement>{};
    rawMeas.forEach((k, v) {
      parsedMeas[k.toString()] = GarmentMeasurement.fromMap(Map<String, dynamic>.from(v as Map));
    });

    return OrderRecord(
      id: map['id'] as int?,
      challanNo: (map['challan_no'] as num?)?.toInt() ?? 1001,
      customerName: map['customer_name'] as String? ?? '',
      customerPhone: map['customer_phone'] as String? ?? '',
      normalizedPhone: map['normalized_phone'] as String? ?? '',
      orderDate: DateTime.tryParse(map['order_date'] as String? ?? '') ?? DateTime.now(),
      deliveryDate: DateTime.tryParse(map['delivery_date'] as String? ?? '') ?? DateTime.now(),
      items: itemsList,
      measurements: parsedMeas,
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0,
      advanceAmount: (map['advance_amount'] as num?)?.toDouble() ?? 0,
      dueAmount: (map['due_amount'] as num?)?.toDouble() ?? 0,
      status: OrderStatus.fromKey(map['status'] as String?),
      note: map['note'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class ShopStats {
  final int totalOrders;
  final int todayOrders;
  final int pendingDeliveries;
  final int todayDeliveries;
  final double totalSales;
  final double totalCollected;
  final double totalDue;
  final double todaySales;

  const ShopStats({
    this.totalOrders = 0,
    this.todayOrders = 0,
    this.pendingDeliveries = 0,
    this.todayDeliveries = 0,
    this.totalSales = 0,
    this.totalCollected = 0,
    this.totalDue = 0,
    this.todaySales = 0,
  });
}
