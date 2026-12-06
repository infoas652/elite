class Fabric {
  final int id;
  final String name;
  final String nameAr;
  final String? descriptionAr;
  final String category;
  final String? imageUrl;
  final bool isActive;

  Fabric({
    required this.id,
    required this.name,
    required this.nameAr,
    this.descriptionAr,
    required this.category,
    this.imageUrl,
    this.isActive = true,
  });

  factory Fabric.fromJson(Map<String, dynamic> json) => Fabric(
    id: json['id'],
    name: json['name'] ?? '',
    nameAr: json['name_ar'] ?? '',
    descriptionAr: json['description_ar'],
    category: json['category'] ?? 'neutral',
    imageUrl: json['image_url'],
    isActive: json['is_active'] == 1 || json['is_active'] == true,
  );
}
