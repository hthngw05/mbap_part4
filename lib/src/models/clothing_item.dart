import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class ClothingItem {
  final String id;
  final String name;
  final String? category;
  final String? color;
  final String? material;
  final int wearCount;
  final String? imagePath; // Local path for images (mobile)
  final String? imageUrl; // Base64 data URL (web) or network URL
  final DateTime createdAt;
  final DateTime updatedAt;
  final String userId; // To associate items with users

  const ClothingItem({
    required this.id,
    required this.name,
    this.category,
    this.color,
    this.material,
    this.wearCount = 0,
    this.imagePath,
    this.imageUrl, // NEW FIELD
    required this.createdAt,
    required this.updatedAt,
    required this.userId,
  });

  // NEW GETTER - Get the appropriate image source for current platform
  String? get displayImageUrl {
    if (kIsWeb) {
      return imageUrl; // Use base64 data URL on web
    } else {
      return imagePath; // Use local file path on mobile
    }
  }

  // Factory constructor for creating new items
  factory ClothingItem.create({
    required String name,
    required String userId,
    String? category,
    String? color,
    String? material,
    int wearCount = 0,
    String? imagePath,
    String? imageUrl, // NEW PARAMETER
  }) {
    final now = DateTime.now();
    return ClothingItem(
      id: '', // Firestore will generate this
      name: name,
      userId: userId,
      category: category,
      color: color,
      material: material,
      wearCount: wearCount,
      imagePath: imagePath,
      imageUrl: imageUrl, // NEW FIELD
      createdAt: now,
      updatedAt: now,
    );
  }

  ClothingItem copyWith({
    String? id,
    String? name,
    String? category,
    String? color,
    String? material,
    int? wearCount,
    String? imagePath,
    String? imageUrl, // NEW PARAMETER
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
  }) {
    return ClothingItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      color: color ?? this.color,
      material: material ?? this.material,
      wearCount: wearCount ?? this.wearCount,
      imagePath: imagePath ?? this.imagePath,
      imageUrl: imageUrl ?? this.imageUrl, // NEW FIELD
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      userId: userId ?? this.userId,
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'category': category,
      'color': color,
      'material': material,
      'wearCount': wearCount,
      'imagePath': imagePath,
      'imageUrl': imageUrl, // NEW FIELD
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'userId': userId,
    };
  }

  // Create from Firestore document
  factory ClothingItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClothingItem(
      id: doc.id,
      name: data['name'] ?? '',
      category: data['category'],
      color: data['color'],
      material: data['material'],
      wearCount: data['wearCount'] ?? 0,
      imagePath: data['imagePath'],
      imageUrl: data['imageUrl'], // NEW FIELD
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      userId: data['userId'] ?? '',
    );
  }

  @override
  String toString() {
    return 'ClothingItem(id: $id, name: $name, category: $category, userId: $userId)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ClothingItem && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
