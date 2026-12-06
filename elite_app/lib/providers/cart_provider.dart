import 'package:flutter/material.dart';
import '../models/cart_item.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  int get itemCount => _items.length;
  double get totalMeters => _items.fold(0, (sum, item) => sum + item.meters);

  void addItem(CartItem item) {
    final existingIndex = _items.indexWhere((e) => e.fabricColorId == item.fabricColorId);
    if (existingIndex >= 0) {
      _items[existingIndex].meters += item.meters;
    } else {
      _items.add(item);
    }
    notifyListeners();
  }

  void removeItem(int fabricColorId) {
    _items.removeWhere((e) => e.fabricColorId == fabricColorId);
    notifyListeners();
  }

  void updateMeters(int fabricColorId, double meters) {
    final item = _items.firstWhere((e) => e.fabricColorId == fabricColorId);
    item.meters = meters;
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }

  List<Map<String, dynamic>> toOrderJson() => _items.map((e) => e.toOrderJson()).toList();
}
