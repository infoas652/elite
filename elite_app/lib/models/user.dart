class User {
  final int id;
  final String name;
  final String phone;
  final String address;

  User({required this.id, required this.name, required this.phone, required this.address});

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'],
    name: json['name'] ?? '',
    phone: json['phone'] ?? '',
    address: json['address'] ?? '',
  );
}
