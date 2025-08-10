import 'package:firebase_auth/firebase_auth.dart';

enum AccountTier {
  free,
  premium;

  String get displayName {
    switch (this) {
      case AccountTier.free:
        return 'Free';
      case AccountTier.premium:
        return 'Premium';
    }
  }
}

class UserModel {
  final String uid;
  final String email;
  final String? displayName;
  final String? profilePicture;
  final AccountTier accountTier;
  final DateTime? premiumExpiresAt;
  final int dailyOutfitGenerations;
  final DateTime? lastGenerationDate;
  final String themeMode;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.uid,
    required this.email,
    this.displayName,
    this.profilePicture,
    this.accountTier = AccountTier.free,
    this.premiumExpiresAt,
    this.dailyOutfitGenerations = 0,
    this.lastGenerationDate,
    this.themeMode = 'light',
    this.createdAt,
    this.updatedAt,
  });

  // Create UserModel from Firebase Auth during initial signup
  factory UserModel.fromAuth(User user) {
    return UserModel(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      profilePicture: null,
      accountTier: AccountTier.free,
      premiumExpiresAt: null,
      dailyOutfitGenerations: 0,
      lastGenerationDate: null,
      themeMode: 'light',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  // Create UserModel from Firestore Map
  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      email: map['email'] ?? '',
      displayName: map['displayName'],
      profilePicture: map['profilePicture'],
      accountTier: AccountTier.values.firstWhere(
        (tier) => tier.name == (map['accountTier'] ?? 'free'),
        orElse: () => AccountTier.free,
      ),
      premiumExpiresAt: map['premiumExpiresAt']?.toDate(),
      dailyOutfitGenerations: map['dailyOutfitGenerations'] ?? 0,
      lastGenerationDate: map['lastGenerationDate']?.toDate(),
      themeMode: map['themeMode'] ?? 'light',
      createdAt: map['createdAt']?.toDate(),
      updatedAt: map['updatedAt']?.toDate(),
    );
  }

  // Convert to Firestore document format
  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'profilePicture': profilePicture,
      'accountTier': accountTier.name,
      'premiumExpiresAt': premiumExpiresAt,
      'dailyOutfitGenerations': dailyOutfitGenerations,
      'lastGenerationDate': lastGenerationDate,
      'themeMode': themeMode,
      'updatedAt': DateTime.now(),
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? profilePicture,
    AccountTier? accountTier,
    DateTime? premiumExpiresAt,
    int? dailyOutfitGenerations,
    DateTime? lastGenerationDate,
    String? themeMode,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      profilePicture: profilePicture ?? this.profilePicture,
      accountTier: accountTier ?? this.accountTier,
      premiumExpiresAt: premiumExpiresAt ?? this.premiumExpiresAt,
      dailyOutfitGenerations:
          dailyOutfitGenerations ?? this.dailyOutfitGenerations,
      lastGenerationDate: lastGenerationDate ?? this.lastGenerationDate,
      themeMode: themeMode ?? this.themeMode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  // Check if user has active premium subscription
  bool get isPremiumActive {
    if (accountTier == AccountTier.free) return false;
    if (premiumExpiresAt == null) return true; // Lifetime premium
    return DateTime.now().isBefore(premiumExpiresAt!);
  }

  bool get isFree => !isPremiumActive;

  bool get isPremium => isPremiumActive && accountTier == AccountTier.premium;

  AccountTier get effectiveTier =>
      isPremiumActive ? accountTier : AccountTier.free;

  // Daily outfit generation limits
  int get maxDailyGenerations {
    switch (effectiveTier) {
      case AccountTier.free:
        return 3;
      case AccountTier.premium:
        return -1;
    }
  }

  bool get canGenerateOutfit {
    if (effectiveTier == AccountTier.premium) return true; // Unlimited

    final now = DateTime.now();
    final lastGenDate = lastGenerationDate;

    // Reset count for new day
    bool isNewDay =
        lastGenDate == null ||
        now.day != lastGenDate.day ||
        now.month != lastGenDate.month ||
        now.year != lastGenDate.year;

    int currentGenerations = isNewDay ? 0 : dailyOutfitGenerations;
    return currentGenerations < maxDailyGenerations;
  }

  // Get remaining outfit generations for the day
  int get remainingGenerations {
    if (effectiveTier == AccountTier.premium) return -1; // Unlimited

    final now = DateTime.now();
    final lastGenDate = lastGenerationDate;

    bool isNewDay =
        lastGenDate == null ||
        now.day != lastGenDate.day ||
        now.month != lastGenDate.month ||
        now.year != lastGenDate.year;

    int currentGenerations = isNewDay ? 0 : dailyOutfitGenerations;
    return (maxDailyGenerations - currentGenerations).clamp(
      0,
      maxDailyGenerations,
    );
  }
}
