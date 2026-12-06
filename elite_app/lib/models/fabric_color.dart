class FabricColor {
  final int id;
  final int fabricId;
  final String nameAr;
  final String code;
  final String hexColor;
  final String? imageUrl;
  final double minOrderMeters;
  final bool available;

  FabricColor({
    required this.id,
    required this.fabricId,
    required this.nameAr,
    required this.code,
    required this.hexColor,
    this.imageUrl,
    this.minOrderMeters = 1,
    this.available = true,
  });

  factory FabricColor.fromJson(Map<String, dynamic> json) => FabricColor(
    id: json['id'],
    fabricId: json['fabric_id'],
    nameAr: json['name_ar'] ?? '',
    code: json['code'] ?? '',
    hexColor: json['hex_color'] ?? '#CCCCCC',
    imageUrl: json['image_url'],
    minOrderMeters: double.tryParse(json['min_order_meters'].toString()) ?? 1,
    available: json['available'] == 1 || json['available'] == true,
  );

  int get colorValue {
    final hex = hexColor.replaceFirst('#', '');
    return int.tryParse('FF$hex', radix: 16) ?? 0xFFCCCCCC;
  }
}
