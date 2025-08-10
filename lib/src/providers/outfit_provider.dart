import 'package:efit/src/services/outfit_generation_service.dart';
import 'package:flutter/material.dart';
import 'package:efit/src/models/outfit.dart';
import 'package:efit/src/models/clothing_item.dart';
import 'package:efit/src/services/outfit_service.dart';
import 'package:efit/src/providers/clothing_item_provider.dart';
import 'dart:async';

class OutfitProvider extends ChangeNotifier {
  final OutfitGenerationService _generationService = OutfitGenerationService();
  final OutfitService _outfitService = OutfitService();

  List<OutfitWithItems> _outfits = [];
  OutfitWithItems? _currentGeneratedOutfit;
  bool _isGenerating = false;
  bool _isLoading = false;
  String? _error;

  // Filter state
  String _currentOccasionFilter = 'All';
  String _currentSeasonFilter = 'All';
  String _currentSearchQuery = '';
  StreamSubscription<List<Outfit>>? _outfitsSubscription;

  // Getters
  List<OutfitWithItems> get outfits => List.unmodifiable(_outfits);
  OutfitWithItems? get currentGeneratedOutfit => _currentGeneratedOutfit;
  bool get isGenerating => _isGenerating;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get outfitCount => _outfits.length;
  String get currentOccasionFilter => _currentOccasionFilter;
  String get currentSeasonFilter => _currentSeasonFilter;
  String get currentSearchQuery => _currentSearchQuery;

  @override
  void dispose() {
    _outfitsSubscription?.cancel();
    super.dispose();
  }

  // Load outfits with filters applied
  Future<void> loadFilteredOutfits(
    ClothingItemProvider clothingProvider, {
    String? occasion,
    String? season,
    String? searchQuery,
  }) async {
    _setLoading(true);
    _clearError();

    // Update filter state
    if (occasion != null) _currentOccasionFilter = occasion;
    if (season != null) _currentSeasonFilter = season;
    if (searchQuery != null) _currentSearchQuery = searchQuery;

    try {
      final savedOutfits = await _outfitService.getFilteredOutfits(
        occasion: _currentOccasionFilter == 'All'
            ? null
            : _currentOccasionFilter,
        season: _currentSeasonFilter == 'All' ? null : _currentSeasonFilter,
        searchTerm: _currentSearchQuery.isEmpty ? null : _currentSearchQuery,
      );

      _outfits.clear();

      // Convert to OutfitWithItems by finding the actual clothing items
      for (final outfit in savedOutfits) {
        final items = <ClothingItem>[];

        for (final itemId in outfit.itemIds) {
          final item = clothingProvider.getItemById(itemId);
          if (item != null) {
            items.add(item);
          }
        }

        // Only include outfits where we found all items
        if (items.length == outfit.itemIds.length) {
          _outfits.add(OutfitWithItems(outfit: outfit, items: items));
        }
      }
      notifyListeners();
    } catch (e) {
      _setError('Failed to load outfits: $e');
    } finally {
      _setLoading(false);
    }
  }

  // NEW - Start real-time filtered stream
  void startFilteredStream(
    ClothingItemProvider clothingProvider, {
    String? occasion,
    String? season,
  }) {
    // Cancel existing subscription
    _outfitsSubscription?.cancel();

    // Update filter state
    if (occasion != null) _currentOccasionFilter = occasion;
    if (season != null) _currentSeasonFilter = season;

    try {
      _outfitsSubscription = _outfitService
          .getFilteredOutfitsStream(
            occasion: _currentOccasionFilter == 'All'
                ? null
                : _currentOccasionFilter,
            season: _currentSeasonFilter == 'All' ? null : _currentSeasonFilter,
          )
          .listen(
            (outfits) async {
              await _updateOutfitsFromStream(outfits, clothingProvider);
            },
            onError: (error) {
              _setError('Real-time updates failed: $error');
            },
          );
    } catch (e) {
      _setError('Failed to start real-time updates: $e');
    }
  }

  // Apply search filter (client-side for real-time search)
  void applySearchFilter(String searchQuery) {
    _currentSearchQuery = searchQuery;

    if (searchQuery.isEmpty) {
      // If no search query, reload with current filters
      notifyListeners();
      return;
    }

    // Apply search filter to current outfits in memory for instant results
    final searchLower = searchQuery.toLowerCase();
    // Note: This filters the already loaded outfits, for full search use loadFilteredOutfits
    notifyListeners();
  }

  // NEW - Clear all filters
  void clearAllFilters(ClothingItemProvider clothingProvider) {
    _currentOccasionFilter = 'All';
    _currentSeasonFilter = 'All';
    _currentSearchQuery = '';

    loadFilteredOutfits(clothingProvider);
  }

  // NEW - Update filter and reload
  void updateOccasionFilter(
    String occasion,
    ClothingItemProvider clothingProvider,
  ) {
    if (_currentOccasionFilter != occasion) {
      _currentOccasionFilter = occasion;
      loadFilteredOutfits(clothingProvider, occasion: occasion);
    }
  }

  void updateSeasonFilter(
    String season,
    ClothingItemProvider clothingProvider,
  ) {
    if (_currentSeasonFilter != season) {
      _currentSeasonFilter = season;
      loadFilteredOutfits(clothingProvider, season: season);
    }
  }

  // Helper method to update outfits from stream
  Future<void> _updateOutfitsFromStream(
    List<Outfit> outfits,
    ClothingItemProvider clothingProvider,
  ) async {
    _outfits.clear();

    // Convert to OutfitWithItems
    for (final outfit in outfits) {
      final items = <ClothingItem>[];

      for (final itemId in outfit.itemIds) {
        final item = clothingProvider.getItemById(itemId);
        if (item != null) {
          items.add(item);
        }
      }

      // Only include outfits where we found all items
      if (items.length == outfit.itemIds.length) {
        _outfits.add(OutfitWithItems(outfit: outfit, items: items));
      }
    }

    // Apply client-side search filter if active
    if (_currentSearchQuery.isNotEmpty) {
      final searchLower = _currentSearchQuery.toLowerCase();
      _outfits = _outfits.where((outfitWithItems) {
        return outfitWithItems.outfit.name.toLowerCase().contains(searchLower);
      }).toList();
    }
    notifyListeners();
  }

  // Updated loadOutfits method (now uses filtering)
  Future<void> loadOutfits(ClothingItemProvider clothingProvider) async {
    await loadFilteredOutfits(clothingProvider);
  }

  // Generate a new outfit
  Future<OutfitWithItems?> generateOutfit({
    required ClothingItemProvider clothingProvider,
  }) async {
    _setGenerating(true);
    _clearError();

    try {
      final availableItems = clothingProvider.items;

      if (availableItems.length < 2) {
        throw Exception(
          'You need at least 2 clothing items to generate an outfit. Add more items to your closet!',
        );
      }
      final generatedOutfit = _generationService.generateOutfit(
        availableItems: availableItems,
      );

      if (generatedOutfit == null) {
        throw Exception(
          'Unable to generate an outfit with your current items. Try adding more variety to your closet!',
        );
      }

      _currentGeneratedOutfit = generatedOutfit;

      notifyListeners();
      return generatedOutfit;
    } catch (e) {
      _setError('Failed to generate outfit: $e');
      return null;
    } finally {
      _setGenerating(false);
    }
  }

  // Save the currently generated outfit
  Future<bool> saveCurrentOutfit({
    String? customName,
    String? occasion,
    String? season,
  }) async {
    if (_currentGeneratedOutfit == null) {
      _setError('No outfit to save');
      return false;
    }

    _setLoading(true);
    _clearError();

    try {
      final outfitToSave = _currentGeneratedOutfit!.outfit.copyWith(
        name: customName ?? _currentGeneratedOutfit!.outfit.name,
        occasion: occasion,
        season: season,
      );

      final savedOutfit = await _outfitService.createOutfit(outfitToSave);

      final savedOutfitWithItems = OutfitWithItems(
        outfit: savedOutfit,
        items: _currentGeneratedOutfit!.items,
      );

      _outfits.insert(0, savedOutfitWithItems); // Add to beginning

      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to save outfit: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Delete an outfit
  Future<bool> deleteOutfit(String outfitId) async {
    _setLoading(true);
    _clearError();

    try {
      final success = await _outfitService.deleteOutfit(outfitId);

      if (success) {
        _outfits.removeWhere(
          (outfitWithItems) => outfitWithItems.outfit.id == outfitId,
        );
        notifyListeners();
      }

      return success;
    } catch (e) {
      _setError('Failed to delete outfit: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Increment times worn for an outfit
  Future<bool> wearOutfit(String outfitId) async {
    try {
      await _outfitService.incrementTimesWorn(outfitId);
      // Update local data
      final index = _outfits.indexWhere((o) => o.outfit.id == outfitId);
      if (index != -1) {
        final updatedOutfit = _outfits[index].outfit.copyWith(
          timesWorn: _outfits[index].outfit.timesWorn + 1,
        );
        _outfits[index] = OutfitWithItems(
          outfit: updatedOutfit,
          items: _outfits[index].items,
        );
        notifyListeners();
      }

      return true;
    } catch (e) {
      _setError('Failed to update wear count: $e');
      return false;
    }
  }

  // Get outfit statistics
  Map<String, dynamic> getOutfitStatistics() {
    if (_outfits.isEmpty) {
      return {
        'totalOutfits': 0,
        'totalTimesWorn': 0,
        'averageTimesWorn': 0.0,
        'mostWornOutfit': null,
        'favoriteColors': <String>[],
        'favoriteCategories': <String>[],
      };
    }

    final totalTimesWorn = _outfits.fold<int>(
      0,
      (sum, outfit) => sum + outfit.outfit.timesWorn,
    );

    final mostWornOutfit = _outfits.reduce(
      (a, b) => a.outfit.timesWorn > b.outfit.timesWorn ? a : b,
    );

    // Analyze favorite colors
    final colorCounts = <String, int>{};
    for (final outfitWithItems in _outfits) {
      for (final item in outfitWithItems.items) {
        if (item.color != null) {
          colorCounts[item.color!] = (colorCounts[item.color!] ?? 0) + 1;
        }
      }
    }

    // Analyze favorite categories
    final categoryCounts = <String, int>{};
    for (final outfitWithItems in _outfits) {
      for (final item in outfitWithItems.items) {
        if (item.category != null) {
          categoryCounts[item.category!] =
              (categoryCounts[item.category!] ?? 0) + 1;
        }
      }
    }

    final favoriteColors = colorCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value))
      ..take(5);

    final favoriteCategories = categoryCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value))
      ..take(5);

    return {
      'totalOutfits': _outfits.length,
      'totalTimesWorn': totalTimesWorn,
      'averageTimesWorn': _outfits.isEmpty
          ? 0.0
          : totalTimesWorn / _outfits.length,
      'mostWornOutfit': mostWornOutfit,
      'favoriteColors': favoriteColors.map((e) => e.key).toList(),
      'favoriteCategories': favoriteCategories.map((e) => e.key).toList(),
    };
  }

  // Clear current generated outfit
  void clearCurrentOutfit() {
    _currentGeneratedOutfit = null;
    notifyListeners();
  }

  // Regenerate outfit (create a new one)
  Future<OutfitWithItems?> regenerateOutfit({
    required ClothingItemProvider clothingProvider,
    String? preferredOccasion,
    String? preferredSeason,
    List<String>? excludeCategories,
  }) async {
    return generateOutfit(clothingProvider: clothingProvider);
  }

  // Get outfits by occasion (using filtered method)
  List<OutfitWithItems> getOutfitsByOccasion(String occasion) {
    return _outfits
        .where(
          (outfit) =>
              outfit.outfit.occasion?.toLowerCase() == occasion.toLowerCase(),
        )
        .toList();
  }

  // Get outfits by season (using filtered method)
  List<OutfitWithItems> getOutfitsBySeason(String season) {
    return _outfits
        .where(
          (outfit) =>
              outfit.outfit.season?.toLowerCase() == season.toLowerCase(),
        )
        .toList();
  }

  // NEW - Get filtered outfits (client-side, for currently loaded outfits)
  List<OutfitWithItems> getFilteredOutfits({
    String? occasion,
    String? season,
    String? searchQuery,
  }) {
    var filteredOutfits = _outfits;

    // Apply occasion filter
    if (occasion != null && occasion != 'All') {
      filteredOutfits = filteredOutfits
          .where(
            (outfit) =>
                outfit.outfit.occasion?.toLowerCase() == occasion.toLowerCase(),
          )
          .toList();
    }

    // Apply season filter
    if (season != null && season != 'All') {
      filteredOutfits = filteredOutfits
          .where(
            (outfit) =>
                outfit.outfit.season?.toLowerCase() == season.toLowerCase(),
          )
          .toList();
    }

    // Apply search filter
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final searchLower = searchQuery.toLowerCase();
      filteredOutfits = filteredOutfits
          .where(
            (outfit) => outfit.outfit.name.toLowerCase().contains(searchLower),
          )
          .toList();
    }

    return filteredOutfits;
  }

  // NEW - Get outfit statistics from server
  Future<Map<String, dynamic>> getServerStatistics() async {
    try {
      return await _outfitService.getOutfitStatistics();
    } catch (e) {
      return getOutfitStatistics(); // Fallback to local statistics
    }
  }

  // Private helper methods
  void _setGenerating(bool generating) {
    _isGenerating = generating;
    notifyListeners();
  }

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
