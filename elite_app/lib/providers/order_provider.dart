import 'package:flutter/material.dart';
import '../models/order.dart';
import '../services/api_service.dart';

class OrderProvider extends ChangeNotifier {
  final ApiService _api;
  List<Order> _orders = [];
  bool _isLoading = false;
  String? _error;

  OrderProvider(this._api);

  List<Order> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadOrders() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final list = await _api.getList('/orders');
      _orders = list.map((e) => Order.fromJson(e)).toList();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'خطأ في تحميل الطلبات';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<Order?> getOrder(int id) async {
    try {
      final data = await _api.get('/orders/$id');
      return Order.fromJson(data);
    } catch (e) {
      return null;
    }
  }

  Future<int?> placeOrder(List<Map<String, dynamic>> items, {String? notes}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _api.post('/orders', {'items': items, 'notes': notes});
      await loadOrders();
      return data['order_id'];
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'خطأ في إرسال الطلب';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }
}
