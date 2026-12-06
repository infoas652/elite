class CartItem {
  final int fabricColorId;
  final String colorName;
  final String colorCode;
  final String? imageUrl;
  final String fabricName;
  double meters;

  CartItem({
    required this.fabricColorId,
    required this.colorName,
    required this.colorCode,
    this.imageUrl,
    required this.fabricName,
    required this.meters,
  });

  Map<String, dynamic> toOrderJson() => {
    'fabric_color_id': fabricColorId,
    'meters': meters,
  };
}
