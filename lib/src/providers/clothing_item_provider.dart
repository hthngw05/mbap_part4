import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:efit/src/models/clothing_item.dart';
import 'package:efit/src/services/clothing_item_service.dart';
import 'dart:async';

class ClothingItemProvider extends ChangeNotifier {
  final ClothingItemService _service = ClothingItemService();

  List<ClothingItem> _items = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription<List<ClothingItem>>? _itemsSubscription;

  // Filter state
  String _currentCategoryFilter = 'All';
  String _currentColorFilter = 'All';
  String _currentMaterialFilter = 'All';
  String _currentSearchQuery = '';

  // Getters
  List<ClothingItem> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get itemCount => _items.length;
  String get currentCategoryFilter => _currentCategoryFilter;
  String get currentColorFilter => _currentColorFilter;
  String get currentMaterialFilter => _currentMaterialFilter;
  String get currentSearchQuery => _currentSearchQuery;

  ClothingItemProvider() {
    print('ClothingItemProvider initialized');
    // Listen to auth state changes
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        print('User signed in, starting to listen for items');
        startListening();
      } else {
        print('User signed out, stopping listener');
        stopListening();
        _items.clear();
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    stopListening();
    super.dispose();
  }

  // NEW - Load items with filters applied on server
  Future<void> loadFilteredItems({
    String? category,
    String? color,
    String? material,
    String? searchQuery,
  }) async {
    _setLoading(true);
    _clearError();

    // Update filter state
    if (category != null) _currentCategoryFilter = category;
    if (color != null) _currentColorFilter = color;
    if (material != null) _currentMaterialFilter = material;
    if (searchQuery != null) _currentSearchQuery = searchQuery;

    try {
      print(
        '📥 Loading filtered items - category: $_currentCategoryFilter, color: $_currentColorFilter, material: $_currentMaterialFilter, search: $_currentSearchQuery',
      );

      _items = await _service.getFilteredItems(
        category: _currentCategoryFilter == 'All'
            ? null
            : _currentCategoryFilter,
        color: _currentColorFilter == 'All' ? null : _currentColorFilter,
        material: _currentMaterialFilter == 'All'
            ? null
            : _currentMaterialFilter,
        searchTerm: _currentSearchQuery.isEmpty ? null : _currentSearchQuery,
      );

      print('✅ Loaded ${_items.length} filtered items');
      notifyListeners();
    } catch (e) {
      print('❌ Error loading filtered items: $e');
      _setError('Failed to load items: $e');
    } finally {
      _setLoading(false);
    }
  }

  // NEW - Start real-time filtered stream
  void startFilteredStream({
    String? category,
    String? color,
    String? material,
  }) {
    // Cancel existing subscription
    _itemsSubscription?.cancel();

    // Update filter state
    if (category != null) _currentCategoryFilter = category;
    if (color != null) _currentColorFilter = color;
    if (material != null) _currentMaterialFilter = material;

    try {
      print(
        '🔄 Starting filtered stream - category: $_currentCategoryFilter, color: $_currentColorFilter, material: $_currentMaterialFilter',
      );

      _itemsSubscription = _service
          .getFilteredItemsStream(
            category: _currentCategoryFilter == 'All'
                ? null
                : _currentCategoryFilter,
            color: _currentColorFilter == 'All' ? null : _currentColorFilter,
            material: _currentMaterialFilter == 'All'
                ? null
                : _currentMaterialFilter,
          )
          .listen(
            (items) async {
              await _updateItemsFromStream(items);
            },
            onError: (error) {
              print('❌ Error in filtered items stream: $error');
              _setError('Real-time updates failed: $error');
            },
          );
    } catch (e) {
      print('❌ Error starting filtered stream: $e');
      _setError('Failed to start real-time updates: $e');
    }
  }

  // NEW - Apply search filter (client-side for real-time search)
  void applySearchFilter(String searchQuery) {
    _currentSearchQuery = searchQuery;

    if (searchQuery.isEmpty) {
      // If no search query, reload with current filters
      notifyListeners();
      return;
    }

    // Apply search filter to current items in memory for instant results
    notifyListeners();
  }

  // NEW - Clear all filters
  void clearAllFilters() {
    _currentCategoryFilter = 'All';
    _currentColorFilter = 'All';
    _currentMaterialFilter = 'All';
    _currentSearchQuery = '';

    loadFilteredItems();
  }

  // NEW - Update filter and reload
  void updateCategoryFilter(String category) {
    if (_currentCategoryFilter != category) {
      _currentCategoryFilter = category;
      loadFilteredItems(category: category);
    }
  }

  void updateColorFilter(String color) {
    if (_currentColorFilter != color) {
      _currentColorFilter = color;
      loadFilteredItems(color: color);
    }
  }

  void updateMaterialFilter(String material) {
    if (_currentMaterialFilter != material) {
      _currentMaterialFilter = material;
      loadFilteredItems(material: material);
    }
  }

  // Helper method to update items from stream
  Future<void> _updateItemsFromStream(List<ClothingItem> items) async {
    _items = items;

    // Apply client-side search filter if active
    if (_currentSearchQuery.isNotEmpty) {
      final searchLower = _currentSearchQuery.toLowerCase();
      _items = _items.where((item) {
        return item.name.toLowerCase().contains(searchLower) ||
            (item.category?.toLowerCase().contains(searchLower) ?? false) ||
            (item.color?.toLowerCase().contains(searchLower) ?? false) ||
            (item.material?.toLowerCase().contains(searchLower) ?? false);
      }).toList();
    }

    print('🔄 Updated from stream: ${_items.length} items');
    notifyListeners();
  }

  // Start listening to real-time updates (updated to use filtering)
  void startListening() {
    loadFilteredItems();
  }

  // Stop listening to updates
  void stopListening() {
    print('Stopping items listener');
    _itemsSubscription?.cancel();
    _itemsSubscription = null;
  }

  // Load all items (manual refresh) - now uses filtering
  Future<void> loadItems() async {
    await loadFilteredItems();
  }

  // Filtered getters (now using current loaded items)
  List<ClothingItem> getItemsByCategory(String category) {
    return _items.where((item) => item.category == category).toList();
  }

  List<ClothingItem> searchItems(String query) {
    final lowercaseQuery = query.toLowerCase();
    return _items.where((item) {
      return item.name.toLowerCase().contains(lowercaseQuery) ||
          (item.category?.toLowerCase().contains(lowercaseQuery) ?? false) ||
          (item.color?.toLowerCase().contains(lowercaseQuery) ?? false) ||
          (item.material?.toLowerCase().contains(lowercaseQuery) ?? false);
    }).toList();
  }

  // NEW - Get filtered items (client-side, for currently loaded items)
  List<ClothingItem> getFilteredItems({
    String? category,
    String? color,
    String? material,
    String? searchQuery,
  }) {
    var filteredItems = _items;

    // Apply category filter
    if (category != null && category != 'All') {
      filteredItems = filteredItems
          .where(
            (item) => item.category?.toLowerCase() == category.toLowerCase(),
          )
          .toList();
    }

    // Apply color filter
    if (color != null && color != 'All') {
      filteredItems = filteredItems
          .where((item) => item.color?.toLowerCase() == color.toLowerCase())
          .toList();
    }

    // Apply material filter
    if (material != null && material != 'All') {
      filteredItems = filteredItems
          .where(
            (item) => item.material?.toLowerCase() == material.toLowerCase(),
          )
          .toList();
    }

    // Apply search filter
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final searchLower = searchQuery.toLowerCase();
      filteredItems = filteredItems.where((item) {
        return item.name.toLowerCase().contains(searchLower) ||
            (item.category?.toLowerCase().contains(searchLower) ?? false) ||
            (item.color?.toLowerCase().contains(searchLower) ?? false) ||
            (item.material?.toLowerCase().contains(searchLower) ?? false);
      }).toList();
    }

    return filteredItems;
  }

  // UPDATED - Create new item with cross-platform support
  Future<ClothingItem?> createItem({
    required String name,
    String? category,
    String? color,
    String? material,
    int wearCount = 0,
    String? imagePath,
    String? imageUrl, // NEW PARAMETER for web support
  }) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      print('Creating new item: $name');

      final newItem = ClothingItem.create(
        name: name,
        userId: currentUser.uid,
        category: category,
        color: color,
        material: material,
        wearCount: wearCount,
        imagePath: imagePath,
        imageUrl: imageUrl, // Pass imageUrl parameter
      );

      final createdItem = await _service.createItem(newItem);
      print('Item created successfully: ${createdItem.id}');
      // Items will be updated via stream listener
      return createdItem;
    } catch (e) {
      print('Error creating item: $e');
      _setError('Failed to create item: $e');
      return null;
    }
  }

  // Update existing item
  Future<bool> updateItem(ClothingItem updatedItem) async {
    try {
      print('Updating item: ${updatedItem.name}');
      await _service.updateItem(updatedItem);
      print('Item updated successfully');
      // Items will be updated via stream listener
      return true;
    } catch (e) {
      print('Error updating item: $e');
      _setError('Failed to update item: $e');
      return false;
    }
  }

  // Delete item
  Future<bool> deleteItem(String id) async {
    try {
      print('Deleting item: $id');
      final success = await _service.deleteItem(id);
      if (success) {
        print('Item deleted successfully');
      }
      // Items will be updated via stream listener
      return success;
    } catch (e) {
      print('Error deleting item: $id');
      _setError('Failed to delete item: $e');
      return false;
    }
  }

  // Get item by ID
  ClothingItem? getItemById(String id) {
    try {
      // Check if id is valid
      if (id.isEmpty) {
        print('Warning: Empty id provided to getItemById');
        return null;
      }

      // Find matching items
      final matchingItems = _items.where((item) => item.id == id);

      if (matchingItems.isEmpty) {
        print(
          'Item with id "$id" not found. Available items: ${_items.length}',
        );
        return null;
      }

      return matchingItems.first;
    } catch (e) {
      print('Error finding item with id "$id": $e');
      print('Items list length: ${_items.length}');
      return null;
    }
  }

  // Increment wear count
  Future<bool> incrementWearCount(String id) async {
    try {
      print('Incrementing wear count for item: $id');
      await _service.incrementWearCount(id);
      print('Wear count incremented successfully');
      // Items will be updated via stream listener
      return true;
    } catch (e) {
      print('Error incrementing wear count: $e');
      _setError('Failed to increment wear count: $e');
      return false;
    }
  }

  // Get statistics
  Map<String, dynamic> getStatistics() {
    final categoryCount = <String, int>{};
    final colorCount = <String, int>{};
    int totalWearCount = 0;

    for (final item in _items) {
      if (item.category != null) {
        categoryCount[item.category!] =
            (categoryCount[item.category!] ?? 0) + 1;
      }
      if (item.color != null) {
        colorCount[item.color!] = (colorCount[item.color!] ?? 0) + 1;
      }
      totalWearCount += item.wearCount;
    }

    return {
      'totalItems': _items.length,
      'totalWearCount': totalWearCount,
      'averageWearCount': _items.isEmpty ? 0.0 : totalWearCount / _items.length,
      'categoryBreakdown': categoryCount,
      'colorBreakdown': colorCount,
      'mostWornItem': _items.isEmpty
          ? null
          : _items.reduce((a, b) => a.wearCount > b.wearCount ? a : b),
      'leastWornItem': _items.isEmpty
          ? null
          : _items.reduce((a, b) => a.wearCount < b.wearCount ? a : b),
    };
  }

  // NEW - Get statistics from server
  Future<Map<String, dynamic>> getServerStatistics() async {
    try {
      return await _service.getItemStatistics();
    } catch (e) {
      print('❌ Error getting server statistics: $e');
      return getStatistics(); // Fallback to local statistics
    }
  }

  // Private helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }
}
