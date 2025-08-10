import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:efit/src/models/clothing_item.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class ClothingItemService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _collection = 'clothing_items';

  String? get _currentUserId => _auth.currentUser?.uid;

  /// Creates new clothing item with base64 image data
  Future<ClothingItem> createItem(ClothingItem item) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      // Ensure item has current user ID
      final itemWithUser = item.copyWith(userId: _currentUserId!);

      // Add to firestore
      final docRef = await _firestore
          .collection(_collection)
          .add(itemWithUser.toFirestore());

      return itemWithUser.copyWith(id: docRef.id);
    } catch (e) {
      throw Exception('Failed to create item: $e');
    }
  }

  /// Retrieves all clothing items for current user
  Future<List<ClothingItem>> getAllItems() async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final querySnapshot = await _firestore
          .collection(_collection)
          .where('userId', isEqualTo: _currentUserId)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => ClothingItem.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to load items: $e');
    }
  }

  /// Retrieves filtered clothing items based on multiple criteria
  Future<List<ClothingItem>> getFilteredItems({
    String? category,
    String? color,
    String? material,
    String? searchTerm,
    int? limit,
  }) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      Query query = _firestore
          .collection(_collection)
          .where('userId', isEqualTo: _currentUserId);

      // Apply Firestore-level filters for better performance
      if (category != null && category != 'All') {
        query = query.where('category', isEqualTo: category);
      }

      if (color != null && color != 'All') {
        query = query.where('color', isEqualTo: color);
      }

      if (material != null && material != 'All') {
        query = query.where('material', isEqualTo: material);
      }

      if (limit != null) {
        query = query.limit(limit);
      }

      final querySnapshot = await query.get();
      var items = querySnapshot.docs
          .map((doc) => ClothingItem.fromFirestore(doc))
          .toList();

      // Apply text search in memory due to Firestore limitations
      if (searchTerm != null && searchTerm.isNotEmpty) {
        final searchLower = searchTerm.toLowerCase();
        items = items.where((item) {
          return item.name.toLowerCase().contains(searchLower) ||
              (item.category?.toLowerCase().contains(searchLower) ?? false) ||
              (item.color?.toLowerCase().contains(searchLower) ?? false) ||
              (item.material?.toLowerCase().contains(searchLower) ?? false);
        }).toList();
      }

      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (e) {
      debugPrint('Error getting filtered items: $e');
      throw Exception('Failed to get filtered items: $e');
    }
  }

  /// Provides real-time stream of filtered clothing items
  Stream<List<ClothingItem>> getFilteredItemsStream({
    String? category,
    String? color,
    String? material,
  }) {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    Query query = _firestore
        .collection(_collection)
        .where('userId', isEqualTo: _currentUserId);

    if (category != null && category != 'All') {
      query = query.where('category', isEqualTo: category);
    }

    if (color != null && color != 'All') {
      query = query.where('color', isEqualTo: color);
    }

    if (material != null && material != 'All') {
      query = query.where('material', isEqualTo: material);
    }

    return query.snapshots().map((snapshot) {
      final items = snapshot.docs
          .map((doc) => ClothingItem.fromFirestore(doc))
          .toList();

      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    });
  }

  /// Provides real-time stream of all user clothing items
  Stream<List<ClothingItem>> getItemsStream() {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    return _firestore
        .collection(_collection)
        .where('userId', isEqualTo: _currentUserId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ClothingItem.fromFirestore(doc))
              .toList(),
        );
  }

  /// Retrieves specific clothing item by ID with ownership verification
  Future<ClothingItem?> getItemById(String id) async {
    try {
      final doc = await _firestore.collection(_collection).doc(id).get();

      if (!doc.exists) return null;

      final item = ClothingItem.fromFirestore(doc);

      if (item.userId != _currentUserId) {
        throw Exception('Unauthorized access to item');
      }

      return item;
    } catch (e) {
      debugPrint('Error getting item: $e');
      return null;
    }
  }

  /// Updates existing clothing item with simplified image handling
  /// Base64 data is stored directly without complex file operations
  Future<ClothingItem> updateItem(ClothingItem updatedItem) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      if (updatedItem.userId != _currentUserId) {
        throw Exception('Unauthorized to update this item');
      }

      debugPrint('Updating item: ${updatedItem.name}');

      final itemToUpdate = updatedItem.copyWith(updatedAt: DateTime.now());

      await _firestore
          .collection(_collection)
          .doc(updatedItem.id)
          .update(itemToUpdate.toFirestore());

      debugPrint('Item updated successfully');
      return itemToUpdate;
    } catch (e) {
      debugPrint('Error updating item: $e');
      throw Exception('Failed to update item: $e');
    }
  }

  /// Deletes clothing item from Firestore
  /// Simplified deletion without file cleanup complexity
  Future<bool> deleteItem(String id) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      // Verify ownership before deletion
      final item = await getItemById(id);
      if (item == null) {
        throw Exception('Item not found');
      }

      // Delete from Firestore (base64 data is stored in document)
      await _firestore.collection(_collection).doc(id).delete();

      debugPrint('Item deleted successfully');
      return true;
    } catch (e) {
      debugPrint('Error deleting item: $e');
      throw Exception('Failed to delete item: $e');
    }
  }

  /// Increments wear counter for sustainability tracking
  Future<void> incrementWearCount(String itemId) async {
    try {
      await _firestore.collection(_collection).doc(itemId).update({
        'wearCount': FieldValue.increment(1),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
      debugPrint('Wear count incremented for item: $itemId');
    } catch (e) {
      debugPrint('Error incrementing wear count: $e');
      throw Exception('Failed to increment wear count: $e');
    }
  }

  /// Convenience methods for specific filtering scenarios
  Future<List<ClothingItem>> getItemsByCategory(String category) async {
    return getFilteredItems(category: category);
  }

  Future<List<ClothingItem>> getItemsByColor(String color) async {
    return getFilteredItems(color: color);
  }

  Future<List<ClothingItem>> searchItems(String searchTerm) async {
    return getFilteredItems(searchTerm: searchTerm);
  }

  Future<List<ClothingItem>> getRecentItems({int limit = 10}) async {
    return getFilteredItems(limit: limit);
  }

  Future<Map<String, dynamic>> getItemStatistics() async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final allItems = await getAllItems();

      if (allItems.isEmpty) {
        return {
          'totalItems': 0,
          'totalWearCount': 0,
          'averageWearCount': 0.0,
          'itemsByCategory': <String, int>{},
          'itemsByColor': <String, int>{},
          'mostWornItem': null,
        };
      }

      final totalWearCount = allItems.fold<int>(
        0,
        (sum, item) => sum + item.wearCount,
      );

      // Analyze wardrobe composition by category
      final categoryCount = <String, int>{};
      for (final item in allItems) {
        if (item.category != null) {
          categoryCount[item.category!] =
              (categoryCount[item.category!] ?? 0) + 1;
        }
      }

      // Analyze color distribution
      final colorCount = <String, int>{};
      for (final item in allItems) {
        if (item.color != null) {
          colorCount[item.color!] = (colorCount[item.color!] ?? 0) + 1;
        }
      }

      // Find most worn item for sustainability insights
      final mostWornItem = allItems.reduce(
        (a, b) => a.wearCount > b.wearCount ? a : b,
      );

      return {
        'totalItems': allItems.length,
        'totalWearCount': totalWearCount,
        'averageWearCount': totalWearCount / allItems.length,
        'itemsByCategory': categoryCount,
        'itemsByColor': colorCount,
        'mostWornItem': mostWornItem,
      };
    } catch (e) {
      throw Exception('Failed to get item statistics: $e');
    }
  }
}
