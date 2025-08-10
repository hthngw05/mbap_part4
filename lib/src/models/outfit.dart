import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:efit/src/models/clothing_item.dart';

class Outfit {
  final String? id;
  final String name;
  final String userId;
  final List<String> itemIds; // References to ClothingItem IDs
  final String? occasion;
  final String? season;
  final String? style;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isGenerated; // True if AI-generated, false if user-created
  final String? generationReason; // Why items were chosen together
  final int timesWorn;

  Outfit({
    this.id,
    required this.name,
    required this.userId,
    required this.itemIds,
    this.occasion,
    this.season,
    this.style,
    required this.createdAt,
    required this.updatedAt,
    this.isGenerated = false,
    this.generationReason,
    this.timesWorn = 0,
  });

  // Factory constructor to create a new outfit
  factory Outfit.create({
    required String name,
    required String userId,
    required List<String> itemIds,
    String? occasion,
    String? season,
    String? style,
    bool isGenerated = false,
    String? generationReason,
  }) {
    final now = DateTime.now();
    return Outfit(
      name: name,
      userId: userId,
      itemIds: itemIds,
      occasion: occasion,
      season: season,
      style: style,
      createdAt: now,
      updatedAt: now,
      isGenerated: isGenerated,
      generationReason: generationReason,
    );
  }

  // Factory constructor from Firestore document
  factory Outfit.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Outfit(
      id: doc.id,
      name: data['name'] ?? '',
      userId: data['userId'] ?? '',
      itemIds: List<String>.from(data['itemIds'] ?? []),
      occasion: data['occasion'],
      season: data['season'],
      style: data['style'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      isGenerated: data['isGenerated'] ?? false,
      generationReason: data['generationReason'],
      timesWorn: data['timesWorn'] ?? 0,
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'userId': userId,
      'itemIds': itemIds,
      'occasion': occasion,
      'season': season,
      'style': style,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isGenerated': isGenerated,
      'generationReason': generationReason,
      'timesWorn': timesWorn,
    };
  }

  // Copy with method for updates
  Outfit copyWith({
    String? id,
    String? name,
    String? userId,
    List<String>? itemIds,
    String? occasion,
    String? season,
    String? style,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isGenerated,
    String? generationReason,
    int? timesWorn,
  }) {
    return Outfit(
      id: id ?? this.id,
      name: name ?? this.name,
      userId: userId ?? this.userId,
      itemIds: itemIds ?? this.itemIds,
      occasion: occasion ?? this.occasion,
      season: season ?? this.season,
      style: style ?? this.style,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isGenerated: isGenerated ?? this.isGenerated,
      generationReason: generationReason ?? this.generationReason,
      timesWorn: timesWorn ?? this.timesWorn,
    );
  }

  @override
  String toString() {
    return 'Outfit(id: $id, name: $name, itemIds: $itemIds)';
  }
}

// Enhanced model that includes the actual clothing items (for display)
class OutfitWithItems {
  final Outfit outfit;
  final List<ClothingItem> items;

  OutfitWithItems({required this.outfit, required this.items});

  // Get items by category for easy display
  Map<String, List<ClothingItem>> get itemsByCategory {
    final Map<String, List<ClothingItem>> grouped = {};
    for (final item in items) {
      final category = item.category ?? 'Other';
      grouped[category] = [...(grouped[category] ?? []), item];
    }
    return grouped;
  }

  // Get the main categories present in this outfit
  List<String> get categories {
    return items.map((item) => item.category ?? 'Other').toSet().toList();
  }

  // Check if outfit has essential pieces (top + bottom)
  bool get isComplete {
    final categories =
        items.map((item) => item.category?.toLowerCase()).toSet();
    final hasTop = categories.any(
      (cat) =>
          cat == 't-shirt' ||
          cat == 'shirt' ||
          cat == 'dress' ||
          cat == 'jacket',
    );
    final hasBottom = categories.any(
      (cat) =>
          cat == 'pants' || cat == 'dress' || cat == 'skirt' || cat == 'shorts',
    );
    return hasTop && (hasBottom || categories.contains('dress'));
  }

  // Get dominant colors in the outfit
  List<String> get colors {
    return items
        .where((item) => item.color != null)
        .map((item) => item.color!)
        .toSet()
        .toList();
  }
}
