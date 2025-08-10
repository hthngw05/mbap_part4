// services/outfit_generation_service.dart
import 'dart:math';
import 'package:efit/src/models/clothing_item.dart';
import 'package:efit/src/models/outfit.dart';

class OutfitGenerationService {
  static const Map<String, List<String>> _colorPairings = {
    'black': ['white', 'grey', 'red', 'blue', 'yellow', 'pink', 'green'],
    'white': ['black', 'grey', 'blue', 'red', 'green', 'navy', 'brown'],
    'grey': ['black', 'white', 'blue', 'red', 'yellow', 'pink'],
    'blue': ['white', 'grey', 'beige', 'brown', 'yellow'],
    'red': ['white', 'black', 'grey', 'beige', 'navy'],
    'green': ['white', 'black', 'beige', 'brown'],
    'yellow': ['black', 'white', 'grey', 'blue', 'navy'],
    'pink': ['black', 'white', 'grey', 'beige'],
    'brown': ['white', 'beige', 'blue', 'green'],
    'navy': ['white', 'red', 'yellow', 'beige'],
    'beige': ['blue', 'red', 'pink', 'brown', 'navy'],
    'purple': ['white', 'black', 'grey', 'beige'],
  };

  // Define clothing item categories for better organization
  static const List<String> _topCategories = ['tops', 't-shirt', 'shirt'];
  static const List<String> _bottomCategories = ['pants', 'shorts', 'skirt'];
  static const List<String> _dressCategories = ['dress'];
  static const List<String> _outerCategories = ['outerwears', 'jacket'];
  static const List<String> _footwearCategories = ['shoes'];
  static const List<String> _accessoryCategories = ['accessories'];

  final Random _random = Random();

  /// Generate a complete outfit from available items (NO FILTERING)
  OutfitWithItems? generateOutfit({
    required List<ClothingItem> availableItems,
  }) {
    print('🎨 Starting outfit generation with ${availableItems.length} items');

    if (availableItems.length < 2) {
      print('❌ Not enough items to create an outfit');
      return null;
    }

    // Try multiple generation attempts for best results
    for (int attempt = 0; attempt < 10; attempt++) {
      print('🔄 Generation attempt ${attempt + 1}');

      final selectedItems = _generateCompleteOutfit(availableItems);

      if (selectedItems.isNotEmpty && _isCompleteOutfit(selectedItems)) {
        final reason = _generateExplanation(selectedItems);

        final outfit = Outfit.create(
          name: _generateOutfitName(selectedItems),
          userId: availableItems.first.userId,
          itemIds: selectedItems.map((item) => item.id!).toList(),
          isGenerated: true,
          generationReason: reason,
        );

        final outfitWithItems = OutfitWithItems(
          outfit: outfit,
          items: selectedItems,
        );

        print(
          '✅ Generated complete outfit: ${outfit.name} with ${selectedItems.length} items',
        );
        print(
          '   Items: ${selectedItems.map((e) => '${e.category}(${e.name})').join(', ')}',
        );
        return outfitWithItems;
      }
    }

    print('❌ Failed to generate complete outfit after all attempts');
    return null;
  }

  /// Generate a complete outfit with proper structure
  List<ClothingItem> _generateCompleteOutfit(
    List<ClothingItem> availableItems,
  ) {
    final Map<String, List<ClothingItem>> itemsByCategory =
        _groupItemsByCategory(availableItems);

    print('📊 Available categories: ${itemsByCategory.keys.toList()}');

    List<ClothingItem> outfitItems = [];

    // STRATEGY 1: Dress-based outfit (dress is a complete top+bottom)
    if (itemsByCategory.containsKey('dress') && _random.nextBool()) {
      print('👗 Trying dress-based outfit');

      final dress = _selectBestItem(itemsByCategory['dress']!);
      outfitItems.add(dress);

      // Add shoes (essential)
      if (itemsByCategory.containsKey('shoes')) {
        final shoes = _selectCompatibleItem(
          itemsByCategory['shoes']!,
          outfitItems,
        );
        if (shoes != null) outfitItems.add(shoes);
      }

      // Add outer layer (optional)
      if (itemsByCategory.containsKey('outerwears') &&
          _random.nextDouble() > 0.3) {
        final outer = _selectCompatibleItem(
          itemsByCategory['outerwears']!,
          outfitItems,
        );
        if (outer != null) outfitItems.add(outer);
      }

      // Add accessories (optional)
      if (itemsByCategory.containsKey('accessories') &&
          _random.nextDouble() > 0.5) {
        final accessory = _selectCompatibleItem(
          itemsByCategory['accessories']!,
          outfitItems,
        );
        if (accessory != null) outfitItems.add(accessory);
      }

      if (_isCompleteOutfit(outfitItems)) {
        print(
          '✅ Generated dress-based outfit with ${outfitItems.length} items',
        );
        return outfitItems;
      }
    }

    // STRATEGY 2: Top + Bottom combination (most common)
    print('👕 Trying top+bottom outfit');
    outfitItems.clear();

    // Step 1: Select a top (ESSENTIAL)
    ClothingItem? selectedTop = _selectTopItem(itemsByCategory);
    if (selectedTop == null) {
      print('❌ No suitable top found');
      return [];
    }
    outfitItems.add(selectedTop);
    print('   Selected top: ${selectedTop.category}(${selectedTop.name})');

    // Step 2: Select a bottom that pairs well (ESSENTIAL)
    ClothingItem? selectedBottom = _selectCompatibleBottom(
      itemsByCategory,
      selectedTop,
    );
    if (selectedBottom == null) {
      print('❌ No suitable bottom found');
      return [];
    }
    outfitItems.add(selectedBottom);
    print(
      '   Selected bottom: ${selectedBottom.category}(${selectedBottom.name})',
    );

    // Step 3: Add shoes (HIGHLY RECOMMENDED)
    if (itemsByCategory.containsKey('shoes')) {
      final shoes = _selectCompatibleItem(
        itemsByCategory['shoes']!,
        outfitItems,
      );
      if (shoes != null) {
        outfitItems.add(shoes);
        print('   Added shoes: ${shoes.name}');
      }
    }

    // Step 4: Add outer layer (OPTIONAL)
    if (itemsByCategory.containsKey('outerwears') &&
        _random.nextDouble() > 0.4) {
      final outer = _selectCompatibleItem(
        itemsByCategory['outerwears']!,
        outfitItems,
      );
      if (outer != null) {
        outfitItems.add(outer);
        print('   Added outerwear: ${outer.name}');
      }
    }

    // Step 5: Add accessories (OPTIONAL)
    if (itemsByCategory.containsKey('accessories') &&
        _random.nextDouble() > 0.6) {
      final accessory = _selectCompatibleItem(
        itemsByCategory['accessories']!,
        outfitItems,
      );
      if (accessory != null) {
        outfitItems.add(accessory);
        print('   Added accessory: ${accessory.name}');
      }
    }

    if (_isCompleteOutfit(outfitItems)) {
      print('✅ Generated top+bottom outfit with ${outfitItems.length} items');
      return outfitItems;
    }

    print('❌ Failed to create complete outfit');
    return [];
  }

  /// Check if outfit is complete (has essential pieces)
  bool _isCompleteOutfit(List<ClothingItem> items) {
    if (items.length < 2) return false;

    final categories =
        items.map((item) => item.category?.toLowerCase()).toSet();

    // Option 1: Has a dress (dress = top + bottom)
    if (categories.any((cat) => _dressCategories.contains(cat))) {
      return true;
    }

    // Option 2: Has both top and bottom
    final hasTop = categories.any((cat) => _topCategories.contains(cat));
    final hasBottom = categories.any((cat) => _bottomCategories.contains(cat));

    return hasTop && hasBottom;
  }

  /// Group items by standardized categories
  Map<String, List<ClothingItem>> _groupItemsByCategory(
    List<ClothingItem> items,
  ) {
    final Map<String, List<ClothingItem>> grouped = {};

    for (final item in items) {
      final category = item.category?.toLowerCase();
      if (category == null) continue;

      // Standardize category names
      String standardCategory;
      if (_topCategories.contains(category)) {
        standardCategory = category; // Keep specific top types
      } else if (_bottomCategories.contains(category)) {
        standardCategory = category; // Keep specific bottom types
      } else if (category == 'dress') {
        standardCategory = 'dress';
      } else if (_outerCategories.contains(category)) {
        standardCategory = 'outerwears';
      } else if (_footwearCategories.contains(category)) {
        standardCategory = 'shoes';
      } else if (_accessoryCategories.contains(category)) {
        standardCategory = 'accessories';
      } else {
        standardCategory = category; // Keep as is for unknown categories
      }

      grouped[standardCategory] = [...(grouped[standardCategory] ?? []), item];
    }

    return grouped;
  }

  /// Select best top item
  ClothingItem? _selectTopItem(
    Map<String, List<ClothingItem>> itemsByCategory,
  ) {
    // Try specific top categories in order of preference
    final topPriority = ['shirt', 'tops', 't-shirt'];

    for (final category in topPriority) {
      if (itemsByCategory.containsKey(category) &&
          itemsByCategory[category]!.isNotEmpty) {
        return _selectBestItem(itemsByCategory[category]!);
      }
    }

    return null;
  }

  /// Select compatible bottom for given top
  ClothingItem? _selectCompatibleBottom(
    Map<String, List<ClothingItem>> itemsByCategory,
    ClothingItem top,
  ) {
    final bottomPriority = ['pants', 'skirt', 'shorts'];

    for (final category in bottomPriority) {
      if (itemsByCategory.containsKey(category) &&
          itemsByCategory[category]!.isNotEmpty) {
        // First try to find color-compatible bottom
        final compatibleBottoms =
            itemsByCategory[category]!
                .where((bottom) => _colorsMatch(top.color, bottom.color))
                .toList();

        if (compatibleBottoms.isNotEmpty) {
          return _selectBestItem(compatibleBottoms);
        }
      }
    }

    // Fallback: any bottom (color matching is nice but not essential)
    for (final category in bottomPriority) {
      if (itemsByCategory.containsKey(category) &&
          itemsByCategory[category]!.isNotEmpty) {
        return _selectBestItem(itemsByCategory[category]!);
      }
    }

    return null;
  }

  /// Select compatible item from category
  ClothingItem? _selectCompatibleItem(
    List<ClothingItem> items,
    List<ClothingItem> existingItems,
  ) {
    if (items.isEmpty) return null;

    // Try to find color-compatible items first
    final compatibleItems =
        items.where((item) {
          return existingItems.any(
            (existing) => _colorsMatch(existing.color, item.color),
          );
        }).toList();

    if (compatibleItems.isNotEmpty) {
      return _selectBestItem(compatibleItems);
    }

    // Fallback to any item
    return _selectBestItem(items);
  }

  /// Check if two colors work well together
  bool _colorsMatch(String? color1, String? color2) {
    if (color1 == null || color2 == null) return true; // Neutral match

    final c1 = color1.toLowerCase();
    final c2 = color2.toLowerCase();

    if (c1 == c2) return true; // Same color

    final pairings1 = _colorPairings[c1] ?? [];
    final pairings2 = _colorPairings[c2] ?? [];

    return pairings1.contains(c2) || pairings2.contains(c1);
  }

  /// Select best item from list, preferring less worn items
  ClothingItem _selectBestItem(List<ClothingItem> items) {
    if (items.length == 1) return items.first;

    // Sort by wear count (prefer less worn items)
    final sortedItems = List<ClothingItem>.from(items)
      ..sort((a, b) => a.wearCount.compareTo(b.wearCount));

    // Take from the least worn half of items
    final topHalf = sortedItems.take((sortedItems.length / 2).ceil()).toList();

    return topHalf[_random.nextInt(topHalf.length)];
  }

  /// Generate an explanation for why items were chosen
  String _generateExplanation(List<ClothingItem> items) {
    if (items.length < 2) return 'A simple, elegant choice.';

    final colors =
        items
            .where((item) => item.color != null)
            .map((item) => item.color!.toLowerCase())
            .toSet()
            .toList();

    final categories =
        items
            .where((item) => item.category != null)
            .map((item) => item.category!)
            .toSet()
            .toList();

    // Outfit structure explanations
    if (categories.contains('dress')) {
      if (items.length > 2) {
        return 'A dress-based outfit with complementary accessories creates an effortlessly complete look.';
      }
      return 'A dress provides a complete, elegant foundation for this outfit.';
    }

    final hasTopAndBottom =
        categories.any((cat) => _topCategories.contains(cat.toLowerCase())) &&
        categories.any((cat) => _bottomCategories.contains(cat.toLowerCase()));

    if (hasTopAndBottom) {
      if (categories.any(
        (cat) => _outerCategories.contains(cat.toLowerCase()),
      )) {
        return 'The layered combination of top, bottom, and outerwear creates depth and visual interest.';
      }
      if (items.length >= 3) {
        return 'This well-balanced outfit combines essential pieces with complementary accessories.';
      }
      return 'A classic top and bottom combination that\'s both comfortable and stylish.';
    }

    // Color-based explanations
    if (colors.length == 1) {
      return 'A monochromatic ${colors.first} outfit creates a cohesive, polished look.';
    }

    if (colors.contains('black') && colors.contains('white')) {
      return 'The timeless black and white combination is both classic and versatile.';
    }

    // Generic explanations based on completeness
    final completeOutfitExplanations = [
      'These pieces work together to create a complete, well-coordinated outfit.',
      'A thoughtfully curated ensemble that balances style and practicality.',
      'This combination ensures you\'re appropriately dressed from head to toe.',
      'All the essential elements come together for a polished appearance.',
      'A complete outfit that covers all the basics while maintaining great style.',
    ];

    return completeOutfitExplanations[_random.nextInt(
      completeOutfitExplanations.length,
    )];
  }

  /// Generate a creative outfit name
  String _generateOutfitName(List<ClothingItem> items) {
    final colors =
        items
            .where((item) => item.color != null)
            .map((item) => item.color!)
            .toSet()
            .toList();

    final categories =
        items
            .where((item) => item.category != null)
            .map((item) => item.category!)
            .toSet()
            .toList();

    // Complete outfit names
    if (categories.contains('dress')) {
      final descriptors = [
        'Complete',
        'Elegant',
        'Polished',
        'Effortless',
        'Chic',
      ];
      return '${descriptors[_random.nextInt(descriptors.length)]} Dress Ensemble';
    }

    if (items.length >= 4) {
      final descriptors = [
        'Full',
        'Complete',
        'Layered',
        'Coordinated',
        'Styled',
      ];
      return '${descriptors[_random.nextInt(descriptors.length)]} Look';
    }

    if (items.length == 3) {
      final descriptors = [
        'Balanced',
        'Essential',
        'Perfect',
        'Classic',
        'Smart',
      ];
      return '${descriptors[_random.nextInt(descriptors.length)]} Trio';
    }

    // Color-based names
    if (colors.length == 1) {
      final adjectives = ['Complete', 'Total', 'Full', 'Perfect', 'Pure'];
      final adj = adjectives[_random.nextInt(adjectives.length)];
      return '$adj ${colors.first}';
    }

    if (colors.length == 2) {
      return '${colors[0]} & ${colors[1]} Complete';
    }

    // Generic complete outfit names
    final completeNames = [
      'Head-to-Toe Style',
      'Complete Confidence',
      'Full Ensemble',
      'Total Look',
      'Complete Package',
      'All-Together Style',
      'Full Outfit',
      'Complete Coordination',
      'Styled & Complete',
      'Full Look',
    ];

    return completeNames[_random.nextInt(completeNames.length)];
  }

  /// Get color compatibility score (0-1) - useful for future features
  double getColorCompatibilityScore(String? color1, String? color2) {
    if (color1 == null || color2 == null) return 0.7; // Neutral score

    final c1 = color1.toLowerCase();
    final c2 = color2.toLowerCase();

    if (c1 == c2) return 1.0; // Perfect match

    final pairings = _colorPairings[c1] ?? [];
    if (pairings.contains(c2)) return 0.9; // Great match

    // Check if both are neutrals
    final neutrals = ['black', 'white', 'grey', 'beige'];
    if (neutrals.contains(c1) && neutrals.contains(c2)) return 0.8;

    return 0.3; // Poor match
  }
}
