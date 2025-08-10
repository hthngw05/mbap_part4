import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:efit/src/constants/app_constant.dart';
import 'package:efit/src/models/user_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Service class that handles all user-related database operations
/// Manages user data synchronization between Firebase Auth and Firestore
class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Retrieves current user data from Firestore, creating new user doc if needed
  /// This ensures data consistency between Firebase Auth and our custom user model
  Future<UserModel?> getCurrentUser() async {
    final authUser = _auth.currentUser;
    if (authUser == null) return null;

    try {
      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(authUser.uid)
          .get();

      if (doc.exists) {
        return UserModel.fromMap(doc.data()!, authUser.uid);
      } else {
        // Auto-create user document for new Firebase Auth users
        final newUser = UserModel.fromAuth(authUser);
        await createUser(newUser);
        return newUser;
      }
    } catch (e) {
      debugPrint('Error getting current user: $e');
      return null;
    }
  }

  /// Creates a new user document in Firestore with server timestamp
  /// Used when a Firebase Auth user doesn't have a corresponding Firestore doc
  Future<void> createUser(UserModel user) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .set({...user.toMap(), 'createdAt': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint('Error creating user: $e');
      rethrow;
    }
  }

  /// Updates existing user document with new data
  /// Used for bulk updates of user profile information
  Future<void> updateUser(UserModel user) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .update(user.toMap());
    } catch (e) {
      debugPrint('Error updating user: $e');
      rethrow;
    }
  }

  /// Updates user profile picture with base64 encoded image data
  /// Profile pictures are stored as data URLs to avoid separate file storage
  Future<void> updateProfilePicture(
    String uid,
    String profilePictureData,
  ) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update({
            'profilePicture': profilePictureData,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('Error updating profile picture: $e');
      rethrow;
    }
  }

  /// Removes profile picture by deleting the field from Firestore
  /// Uses FieldValue.delete() to completely remove the field rather than setting null
  Future<void> removeProfilePicture(String uid) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update({
            'profilePicture': FieldValue.delete(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('Error removing profile picture: $e');
      rethrow;
    }
  }

  /// Updates username in both Firestore and Firebase Auth
  /// Keeps display name synchronized across authentication and database systems
  Future<void> updateUsername(String uid, String displayName) async {
    try {
      // Update Firestore document first
      await _firestore.collection(AppConstants.usersCollection).doc(uid).update(
        {'displayName': displayName, 'updatedAt': FieldValue.serverTimestamp()},
      );

      // Update Firebase Auth profile to maintain consistency
      final authUser = _auth.currentUser;
      if (authUser != null && authUser.uid == uid) {
        await authUser.updateDisplayName(displayName);
        await authUser.reload();
      }
    } catch (e) {
      debugPrint('Error updating username: $e');
      rethrow;
    }
  }

  /// Updates user's subscription tier and expiration date
  /// Used for premium subscription management and access control
  Future<void> updateAccountTier(
    String uid,
    AccountTier tier, {
    DateTime? expiresAt,
  }) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update({
            'accountTier': tier.name,
            'premiumExpiresAt': expiresAt,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('Error updating account tier: $e');
      rethrow;
    }
  }

  /// Records outfit generation and manages daily limits for free users
  /// Resets count daily to implement free tier restrictions
  Future<UserModel?> recordOutfitGeneration(String uid) async {
    try {
      final now = DateTime.now();
      final userDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get();

      if (!userDoc.exists) return null;

      final user = UserModel.fromMap(userDoc.data()!, uid);
      final lastGenDate = user.lastGenerationDate;

      // Check if it's a new day to reset daily limit counter
      bool isNewDay =
          lastGenDate == null ||
          now.day != lastGenDate.day ||
          now.month != lastGenDate.month ||
          now.year != lastGenDate.year;

      int newCount = isNewDay ? 1 : user.dailyOutfitGenerations + 1;

      // Update generation count and timestamp
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update({
            'dailyOutfitGenerations': newCount,
            'lastGenerationDate': now,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      return user.copyWith(
        dailyOutfitGenerations: newCount,
        lastGenerationDate: now,
      );
    } catch (e) {
      debugPrint('Error recording outfit generation: $e');
      return null;
    }
  }

  /// Checks if user has remaining outfit generations based on their tier
  /// Returns false if daily limit reached for free users
  Future<bool> canUserGenerateOutfit(String uid) async {
    try {
      final user = await getCurrentUser();
      return user?.canGenerateOutfit ?? false;
    } catch (e) {
      debugPrint('Error checking generation limit: $e');
      return false;
    }
  }

  /// Deletes all user data from Firestore
  /// Used when user deletes their account - ensures GDPR compliance
  Future<void> deleteUserData(String uid) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .delete();
    } catch (e) {
      debugPrint('Error deleting user data: $e');
      rethrow;
    }
  }

  /// Updates user's preferred theme mode (light/dark/system)
  /// Stores preference for consistent UI experience across sessions
  Future<void> updateThemeMode(String uid, String themeMode) async {
    try {
      await _firestore.collection(AppConstants.usersCollection).doc(uid).update(
        {'themeMode': themeMode, 'updatedAt': FieldValue.serverTimestamp()},
      );
    } catch (e) {
      debugPrint('Error updating theme mode: $e');
      rethrow;
    }
  }
}
