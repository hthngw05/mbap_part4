import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:efit/src/constants/app_constant.dart';
import 'package:efit/src/models/outfit.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OutfitService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _currentUserId => _auth.currentUser?.uid;

  // CREATE - Add new outfit
  Future<Outfit> createOutfit(Outfit outfit) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      print('Creating outfit: ${outfit.name}');

      final outfitWithUser = outfit.copyWith(userId: _currentUserId!);

      final docRef = await _firestore
          .collection(AppConstants.outfitsCollection)
          .add(outfitWithUser.toFirestore());

      print('Outfit created with ID: ${docRef.id}');

      return outfitWithUser.copyWith(id: docRef.id);
    } catch (e) {
      print('Error creating outfit: $e');
      throw Exception('Failed to create outfit: $e');
    }
  }

  // READ - Get all outfits for current user
  Future<List<Outfit>> getAllOutfits() async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final querySnapshot =
          await _firestore
              .collection(AppConstants.outfitsCollection)
              .where('userId', isEqualTo: _currentUserId)
              .get();

      // Sort in memory instead
      final outfits =
          querySnapshot.docs.map((doc) => Outfit.fromFirestore(doc)).toList();

      // Sort by createdAt in memory
      outfits.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return outfits;
    } catch (e) {
      print('Error loading outfits: $e');
      throw Exception('Failed to load outfits: $e');
    }
  }

  // NEW - Get filtered outfits with multiple filters
  Future<List<Outfit>> getFilteredOutfits({
    String? occasion,
    String? season,
    String? searchTerm,
    int? limit,
  }) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      print(
        '🔍 Getting filtered outfits - occasion: $occasion, season: $season, search: $searchTerm',
      );

      Query query = _firestore
          .collection(AppConstants.outfitsCollection)
          .where('userId', isEqualTo: _currentUserId);

      // Apply occasion filter if provided
      if (occasion != null && occasion != 'All') {
        query = query.where('occasion', isEqualTo: occasion);
        print('📋 Applied occasion filter: $occasion');
      }

      // Apply season filter if provided
      if (season != null && season != 'All') {
        query = query.where('season', isEqualTo: season);
        print('🌤️ Applied season filter: $season');
      }

      // Apply limit if provided
      if (limit != null) {
        query = query.limit(limit);
      }

      final querySnapshot = await query.get();
      var outfits =
          querySnapshot.docs.map((doc) => Outfit.fromFirestore(doc)).toList();

      // Apply search filter in memory (since Firestore has limited text search)
      if (searchTerm != null && searchTerm.isNotEmpty) {
        final searchLower = searchTerm.toLowerCase();
        outfits =
            outfits.where((outfit) {
              return outfit.name.toLowerCase().contains(searchLower);
            }).toList();
        print(
          '🔤 Applied search filter: $searchTerm (${outfits.length} results)',
        );
      }

      // Sort by createdAt in memory
      outfits.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      print('✅ Filtered outfits result: ${outfits.length} outfits');
      return outfits;
    } catch (e) {
      print('❌ Error getting filtered outfits: $e');
      throw Exception('Failed to get filtered outfits: $e');
    }
  }

  // NEW - Get real-time filtered outfits stream
  Stream<List<Outfit>> getFilteredOutfitsStream({
    String? occasion,
    String? season,
  }) {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    Query query = _firestore
        .collection(AppConstants.outfitsCollection)
        .where('userId', isEqualTo: _currentUserId);

    // Apply occasion filter if provided
    if (occasion != null && occasion != 'All') {
      query = query.where('occasion', isEqualTo: occasion);
    }

    // Apply season filter if provided
    if (season != null && season != 'All') {
      query = query.where('season', isEqualTo: season);
    }

    return query.snapshots().map((snapshot) {
      final outfits =
          snapshot.docs.map((doc) => Outfit.fromFirestore(doc)).toList();

      // Sort by createdAt in memory
      outfits.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return outfits;
    });
  }

  // READ - Get outfits with real-time updates (simplified)
  Stream<List<Outfit>> getOutfitsStream() {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    return _firestore
        .collection(AppConstants.outfitsCollection)
        .where('userId', isEqualTo: _currentUserId)
        .snapshots()
        .map((snapshot) {
          final outfits =
              snapshot.docs.map((doc) => Outfit.fromFirestore(doc)).toList();

          // Sort by createdAt in memory
          outfits.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return outfits;
        });
  }

  // READ - Get outfit by ID
  Future<Outfit?> getOutfitById(String id) async {
    try {
      final doc =
          await _firestore
              .collection(AppConstants.outfitsCollection)
              .doc(id)
              .get();

      if (!doc.exists) return null;

      final outfit = Outfit.fromFirestore(doc);

      // Check if outfit belongs to current user
      if (outfit.userId != _currentUserId) {
        throw Exception('Unauthorized access to outfit');
      }

      return outfit;
    } catch (e) {
      print('Error getting outfit: $e');
      return null;
    }
  }

  // UPDATE - Update existing outfit
  Future<Outfit> updateOutfit(Outfit updatedOutfit) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      if (updatedOutfit.userId != _currentUserId) {
        throw Exception('Unauthorized to update this outfit');
      }

      print('Updating outfit: ${updatedOutfit.name}');

      final outfitToUpdate = updatedOutfit.copyWith(updatedAt: DateTime.now());

      await _firestore
          .collection(AppConstants.outfitsCollection)
          .doc(updatedOutfit.id)
          .update(outfitToUpdate.toFirestore());

      print('Outfit updated successfully');
      return outfitToUpdate;
    } catch (e) {
      print('Error updating outfit: $e');
      throw Exception('Failed to update outfit: $e');
    }
  }

  // DELETE - Remove outfit
  Future<bool> deleteOutfit(String id) async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      // Get outfit first to check ownership
      final outfit = await getOutfitById(id);
      if (outfit == null) {
        throw Exception('Outfit not found');
      }

      // Delete document from Firestore
      await _firestore
          .collection(AppConstants.outfitsCollection)
          .doc(id)
          .delete();

      print('Outfit deleted successfully');
      return true;
    } catch (e) {
      print('Error deleting outfit: $e');
      throw Exception('Failed to delete outfit: $e');
    }
  }

  // UTILITY - Increment times worn
  Future<void> incrementTimesWorn(String outfitId) async {
    try {
      await _firestore
          .collection(AppConstants.outfitsCollection)
          .doc(outfitId)
          .update({
            'timesWorn': FieldValue.increment(1),
            'updatedAt': Timestamp.fromDate(DateTime.now()),
          });
      print('Times worn incremented for outfit: $outfitId');
    } catch (e) {
      print('Error incrementing times worn: $e');
      throw Exception('Failed to increment times worn: $e');
    }
  }

  // Get outfits by occasion (now using new filtered method)
  Future<List<Outfit>> getOutfitsByOccasion(String occasion) async {
    return getFilteredOutfits(occasion: occasion);
  }

  // Get outfits by season (now using new filtered method)
  Future<List<Outfit>> getOutfitsBySeason(String season) async {
    return getFilteredOutfits(season: season);
  }

  // NEW - Search outfits by name
  Future<List<Outfit>> searchOutfits(String searchTerm) async {
    return getFilteredOutfits(searchTerm: searchTerm);
  }

  // NEW - Get recent outfits (most recently created)
  Future<List<Outfit>> getRecentOutfits({int limit = 10}) async {
    return getFilteredOutfits(limit: limit);
  }

  // NEW - Get outfit statistics
  Future<Map<String, dynamic>> getOutfitStatistics() async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final allOutfits = await getAllOutfits();

      if (allOutfits.isEmpty) {
        return {
          'totalOutfits': 0,
          'totalTimesWorn': 0,
          'averageTimesWorn': 0.0,
          'outfitsByOccasion': <String, int>{},
          'outfitsBySeason': <String, int>{},
          'mostWornOutfit': null,
        };
      }

      final totalTimesWorn = allOutfits.fold<int>(
        0,
        (sum, outfit) => sum + outfit.timesWorn,
      );

      // Count outfits by occasion
      final occasionCounts = <String, int>{};
      for (final outfit in allOutfits) {
        if (outfit.occasion != null) {
          occasionCounts[outfit.occasion!] =
              (occasionCounts[outfit.occasion!] ?? 0) + 1;
        }
      }

      // Count outfits by season
      final seasonCounts = <String, int>{};
      for (final outfit in allOutfits) {
        if (outfit.season != null) {
          seasonCounts[outfit.season!] =
              (seasonCounts[outfit.season!] ?? 0) + 1;
        }
      }

      // Find most worn outfit
      final mostWornOutfit = allOutfits.reduce(
        (a, b) => a.timesWorn > b.timesWorn ? a : b,
      );

      return {
        'totalOutfits': allOutfits.length,
        'totalTimesWorn': totalTimesWorn,
        'averageTimesWorn':
            allOutfits.isEmpty ? 0.0 : totalTimesWorn / allOutfits.length,
        'outfitsByOccasion': occasionCounts,
        'outfitsBySeason': seasonCounts,
        'mostWornOutfit': mostWornOutfit,
      };
    } catch (e) {
      print('Error getting outfit statistics: $e');
      throw Exception('Failed to get outfit statistics: $e');
    }
  }

  // UTILITY - Clear all outfits for current user (useful for testing)
  Future<void> clearAllOutfits() async {
    try {
      if (_currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final batch = _firestore.batch();
      final querySnapshot =
          await _firestore
              .collection(AppConstants.outfitsCollection)
              .where('userId', isEqualTo: _currentUserId)
              .get();

      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      print('All outfits cleared');
    } catch (e) {
      print('Error clearing outfits: $e');
      throw Exception('Failed to clear outfits: $e');
    }
  }
}
