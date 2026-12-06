import 'package:flutter/material.dart';
import '../models/fabric.dart';
import '../models/fabric_color.dart';
import '../models/banner.dart';
import '../services/api_service.dart';

class FabricProvider extends ChangeNotifier {
  final ApiService _api;
  List<Fabric> _fabrics = [];
  List<HomeBanner> _banners = [];
  Map<int, List<FabricColor>> _colorsCache = {};
  bool _isLoading = false;
  String? _error;
  String _selectedCategory = 'all';
  String _searchQuery = '';

  FabricProvider(this._api);

  List<Fabric> get fabrics => _fabrics;
  List<HomeBanner> get banners => _banners;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get selectedCategory => _selectedCategory;

  Future<void> loadBanners() async {
    try {
      final list = await _api.getList('/banners');
      _banners = list.map((e) => HomeBanner.fromJson(e)).toList();
      notifyListeners();
    } catch (_) {}
  }

  void setCategory(String category) {
    _selectedCategory = category;
    loadFabrics();
  }

  void setSearch(String query) {
    _searchQuery = query;
    loadFabrics();
  }

  Future<void> loadFabrics() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      String path = '/fabrics?';
      if (_selectedCategory != 'all') path += 'category=$_selectedCategory&';
      if (_searchQuery.isNotEmpty) path += 'search=$_searchQuery';
      final list = await _api.getList(path);
      _fabrics = list.map((e) => Fabric.fromJson(e)).toList();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'خطأ في تحميل الأقمشة';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<List<FabricColor>> loadColors(int fabricId) async {
    if (_colorsCache.containsKey(fabricId)) return _colorsCache[fabricId]!;
    try {
      final list = await _api.getList('/fabrics/$fabricId/colors');
      final colors = list.map((e) => FabricColor.fromJson(e)).toList();
      _colorsCache[fabricId] = colors;
      return colors;
    } catch (e) {
      return [];
    }
  }

  Future<List<FabricColor>> searchColors(int fabricId, String query) async {
    try {
      final list = await _api.getList('/fabrics/$fabricId/colors?search=$query');
      return list.map((e) => FabricColor.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  void clearCache() {
    _colorsCache.clear();
  }
}
