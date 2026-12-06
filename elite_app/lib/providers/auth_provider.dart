import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api;
  User? _user;
  bool _isLoading = false;
  String? _error;

  AuthProvider(this._api);

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> init() async {
    final token = await StorageService.getToken();
    if (token != null) {
      _api.setToken(token);
      final userData = await StorageService.getUser();
      if (userData != null) {
        _user = User.fromJson(userData);
        notifyListeners();
        // Init notifications and register token
        await NotificationService.init(_api);
        await NotificationService.registerToken();
      }
    }
  }

  Future<bool> login(String phone, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _api.post('/auth/login', {'phone': phone, 'password': password});
      _api.setToken(data['token']);
      await StorageService.saveToken(data['token']);
      await StorageService.saveUser(data['user']);
      _user = User.fromJson(data['user']);
      _isLoading = false;
      notifyListeners();
      // Register for push notifications
      await NotificationService.init(_api);
      await NotificationService.registerToken();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'خطأ في الاتصال بالخادم';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String name, String phone, String address, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _api.post('/auth/register', {
        'name': name, 'phone': phone, 'address': address, 'password': password,
      });
      _api.setToken(data['token']);
      await StorageService.saveToken(data['token']);
      await StorageService.saveUser(data['user']);
      _user = User.fromJson(data['user']);
      _isLoading = false;
      notifyListeners();
      // Register for push notifications
      await NotificationService.init(_api);
      await NotificationService.registerToken();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'خطأ في الاتصال بالخادم';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await NotificationService.unregisterToken();
    _user = null;
    _api.setToken(null);
    await StorageService.clear();
    notifyListeners();
  }
}
