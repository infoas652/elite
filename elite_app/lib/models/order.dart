class Order {
  final int id;
  final int userId;
  final String status;
  final String? notes;
  final DateTime createdAt;
  final List<OrderItem>? items;

  Order({
    required this.id,
    required this.userId,
    required this.status,
    this.notes,
    required this.createdAt,
    this.items,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'],
    userId: json['user_id'],
    status: json['status'] ?? 'pending',
    notes: json['notes'],
    createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    items: json['items'] != null
        ? (json['items'] as List).map((e) => OrderItem.fromJson(e)).toList()
        : null,
  );

  String get statusAr {
    switch (status) {
      case 'pending': return 'بالانتظار';
      case 'accepted': return 'تم القبول';
      case 'cutting': return 'قيد القص';
      case 'delivering': return 'قيد التوصيل';
      case 'delivered': return 'وصلت';
      default: return status;
    }
  }

  int get statusIndex {
    const statuses = ['pending', 'accepted', 'cutting', 'delivering', 'delivered'];
    return statuses.indexOf(status);
  }
}

class OrderItem {
  final int id;
  final int fabricColorId;
  final String? colorName;
  final String? colorCode;
  final String? colorImage;
  final String? fabricName;
  final double meters;

  OrderItem({
    required this.id,
    required this.fabricColorId,
    this.colorName,
    this.colorCode,
    this.colorImage,
    this.fabricName,
    required this.meters,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    id: json['id'],
    fabricColorId: json['fabric_color_id'],
    colorName: json['color_name'],
    colorCode: json['color_code'],
    colorImage: json['color_image'],
    fabricName: json['fabric_name'],
    meters: double.tryParse(json['meters'].toString()) ?? 0,
  );
}
