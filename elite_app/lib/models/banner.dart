class HomeBanner {
  final int id;
  final String? title;
  final String imageUrl;
  final String? linkUrl;

  HomeBanner({
    required this.id,
    this.title,
    required this.imageUrl,
    this.linkUrl,
  });

  factory HomeBanner.fromJson(Map<String, dynamic> json) => HomeBanner(
    id: json['id'],
    title: json['title'],
    imageUrl: json['image_url'] ?? '',
    linkUrl: json['link_url'],
  );
}
