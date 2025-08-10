import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:efit/src/constants/error_handler.dart';
import 'package:efit/src/models/user_model.dart';
import 'package:efit/src/services/firebase_service.dart';
import 'package:efit/src/services/user_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Main authentication and user state management
class FirebaseProvider extends ChangeNotifier {
  final FirebaseService authService = FirebaseService();
  final UserService userService = UserService();
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  UserModel? currentUser;
  String? errorMessage;
  StreamSubscription<DocumentSnapshot>? userDocSubscription;

  // User access getters
  UserModel? get userModel => currentUser;
  String? get profilePictureData => currentUser?.profilePicture;
  AccountTier get accountTier => currentUser?.effectiveTier ?? AccountTier.free;
  bool get isPremium => currentUser?.isPremiumActive ?? false;
  bool get canGenerateOutfit => currentUser?.canGenerateOutfit ?? false;
  int get remainingGenerations => currentUser?.remainingGenerations ?? 0;

  // Firebase auth access
  User? get authUser => authService.currentUser;
  Stream<User?> get authStateChanges => authService.authStateChanges;

  FirebaseProvider() {
    authService.authStateChanges.listen((User? user) {
      if (user != null) {
        setupRealtimeUserUpdates(user.uid);
        if (currentUser == null) {
          loadCurrentUser();
        }
      } else {
        cleanup();
      }
    });
  }

  // Listen for real-time user data changes
  void setupRealtimeUserUpdates(String userId) {
    userDocSubscription?.cancel();

    userDocSubscription = firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .listen(
          (snapshot) {
            if (snapshot.exists && snapshot.data() != null) {
              final userData = snapshot.data()!;
              final updatedUser = UserModel.fromMap(userData, userId);

              // Only update if important data changed
              if (hasSignificantChanges(updatedUser)) {
                currentUser = updatedUser;
                notifyListeners();
              }
            }
          },
          onError: (error) {
            debugPrint('Error listening to user data: $error');
          },
        );
  }

  // Check if user data has important changes
  bool hasSignificantChanges(UserModel newUser) {
    if (currentUser == null) return true;

    return currentUser!.accountTier != newUser.accountTier ||
        currentUser!.premiumExpiresAt != newUser.premiumExpiresAt ||
        currentUser!.displayName != newUser.displayName ||
        currentUser!.profilePicture != newUser.profilePicture;
  }

  void cleanup() {
    userDocSubscription?.cancel();
    currentUser = null;
    errorMessage = null;
    notifyListeners();
  }

  // User login with remember me option
  Future<void> login(
    String email,
    String password, {
    bool isRememberMe = false,
  }) async {
    errorMessage = null;
    notifyListeners();

    try {
      await authService.loginUser(email: email, password: password);
      await handleRememberMe(email, password, isRememberMe);
      await loadCurrentUser();
    } on FirebaseAuthException catch (e) {
      errorMessage = ErrorHandler.getMessage(e);
    }
    notifyListeners();
  }

  // Handle remember me storage
  Future<void> handleRememberMe(
    String email,
    String password,
    bool remember,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remember_me', remember);

    if (remember) {
      await prefs.setString('email', email);
      await prefs.setString('password', password);
    } else {
      await prefs.remove('email');
      await prefs.remove('password');
    }
  }

  // User registration
  Future<void> signup(String email, String password, String username) async {
    errorMessage = null;
    notifyListeners();

    try {
      await authService.signUpUser(
        email: email,
        password: password,
        username: username,
      );
    } on FirebaseAuthException catch (e) {
      errorMessage = ErrorHandler.getMessage(e);
    }
    notifyListeners();
  }

  // Password reset
  Future<void> resetPassword(String email) async {
    try {
      await authService.resetPassword(email: email);
      errorMessage = null;
    } on FirebaseAuthException catch (e) {
      errorMessage = ErrorHandler.getMessage(e);
    }
    notifyListeners();
  }

  // Change password
  Future<void> changePassword(String oldPassword, String newPassword) async {
    try {
      await authService.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
      errorMessage = null;
    } on FirebaseAuthException catch (e) {
      errorMessage = ErrorHandler.getMessage(e);
    }
    notifyListeners();
  }

  // Google sign-in
  Future<void> signInWithGoogle() async {
    try {
      await authService.signInWithGoogle();
      errorMessage = null;
      await loadCurrentUser();
    } on FirebaseAuthException catch (e) {
      errorMessage = ErrorHandler.getMessage(e);
    }
    notifyListeners();
  }

  // Facebook sign-in
  Future<void> signInWithFacebook() async {
    try {
      final userCredential = await authService.signInWithFacebook();
      if (userCredential == null) {
        errorMessage = 'Facebook sign-in failed. Please try again.';
      } else {
        errorMessage = null;
        await loadCurrentUser();
      }
    } catch (e) {
      errorMessage = 'Facebook sign-in failed: $e';
    }
    notifyListeners();
  }

  // Twitter Sign-In
  Future<void> signInWithTwitter() async {
    try {
      // Call the signInWithTwitter method from AuthService
      final userCredential = await authService.signInWithTwitter();
      if (userCredential == null) {
        errorMessage = 'Twitter sign-in failed. Please try again.';
      } else {
        errorMessage = null; // Clear error on success
      }
    } on FirebaseAuthException catch (e) {
      errorMessage = ErrorHandler.getMessage(e);
    } catch (e) {
      errorMessage = 'An error occurred during Twitter sign-in: $e';
    }
    if (errorMessage == null) {
      // If sign-in is successful, load current user data
      await loadCurrentUser();
    }
    notifyListeners();
  }

  // Check for saved login credentials
  Future<void> checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final isRememberMe = prefs.getBool('remember_me') ?? false;

    if (isRememberMe) {
      final email = prefs.getString('email');
      final password = prefs.getString('password');
      if (email != null && password != null) {
        await login(email, password, isRememberMe: true);
      }
    }
  }

  // Sign out from all providers
  Future<void> logout() async {
    await authService.signOutUser();
    await authService.signOutGoogle();
    await authService.signOutFacebook();
    await authService.signOutTwitter();
    cleanup();
    notifyListeners();
  }

  // Delete user account
  Future<void> deleteUserAccount() async {
    try {
      await authService.deleteUserAccount();
      errorMessage = null;
    } on FirebaseAuthException catch (e) {
      errorMessage = ErrorHandler.getMessage(e);
      rethrow;
    } catch (e) {
      errorMessage = 'An unexpected error occurred: $e';
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  // Load current user data from Firestore
  Future<void> loadCurrentUser() async {
    try {
      currentUser = await userService.getCurrentUser();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading user: $e');
    }
  }

  // Refresh user data for subscription updates
  Future<void> refreshUserData() async {
    if (authUser != null) {
      try {
        final freshUser = await userService.getCurrentUser();
        if (freshUser != null) {
          currentUser = freshUser;
          notifyListeners();
        }
      } catch (e) {
        debugPrint('Error refreshing user data: $e');
      }
    }
  }

  // Update profile picture
  Future<void> updateProfilePicture(XFile imageFile) async {
    try {
      errorMessage = null;

      final File file = File(imageFile.path);
      Uint8List imageBytes = await file.readAsBytes();

      if (imageBytes.length > 500 * 1024) {
        throw Exception('Image too large. Please choose a smaller image.');
      }

      final String base64Image = base64Encode(imageBytes);
      final String dataUrl = 'data:image/jpeg;base64,$base64Image';

      if (currentUser != null) {
        await userService.updateProfilePicture(currentUser!.uid, dataUrl);
        currentUser = currentUser!.copyWith(profilePicture: dataUrl);
      }
    } catch (e) {
      errorMessage = e.toString().contains('too large')
          ? 'Image too large. Please choose a smaller image.'
          : 'Failed to upload profile picture: $e';
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  // Remove profile picture
  Future<void> removeProfilePicture() async {
    try {
      errorMessage = null;

      if (currentUser != null) {
        await userService.removeProfilePicture(currentUser!.uid);

        // Update local state
        currentUser = UserModel(
          uid: currentUser!.uid,
          email: currentUser!.email,
          displayName: currentUser!.displayName,
          profilePicture: null,
          accountTier: currentUser!.accountTier,
          premiumExpiresAt: currentUser!.premiumExpiresAt,
          dailyOutfitGenerations: currentUser!.dailyOutfitGenerations,
          lastGenerationDate: currentUser!.lastGenerationDate,
          themeMode: currentUser!.themeMode,
          createdAt: currentUser!.createdAt,
          updatedAt: DateTime.now(),
        );
      }
    } catch (e) {
      errorMessage = 'Failed to remove profile picture: $e';
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  // Update username
  Future<void> updateUsername(String newUsername) async {
    try {
      errorMessage = null;

      if (currentUser != null) {
        await userService.updateUsername(currentUser!.uid, newUsername);

        // Update local state immediately
        final oldUser = currentUser!;
        currentUser = UserModel(
          uid: oldUser.uid,
          email: oldUser.email,
          displayName: newUsername,
          profilePicture: oldUser.profilePicture,
          accountTier: oldUser.accountTier,
          premiumExpiresAt: oldUser.premiumExpiresAt,
          dailyOutfitGenerations: oldUser.dailyOutfitGenerations,
          lastGenerationDate: oldUser.lastGenerationDate,
          themeMode: oldUser.themeMode,
          createdAt: oldUser.createdAt,
          updatedAt: DateTime.now(),
        );

        notifyListeners();

        // Also update Firebase Auth
        final authUser = FirebaseAuth.instance.currentUser;
        if (authUser != null) {
          await authUser.updateDisplayName(newUsername);
          await authUser.reload();
        }
      }
    } catch (e) {
      errorMessage = 'Failed to update username: $e';
      rethrow;
    }
  }

  // Use UserService directly instead of duplicating logic
  Future<bool> recordOutfitGeneration() async {
    try {
      if (currentUser == null) return false;

      currentUser = await userService.recordOutfitGeneration(currentUser!.uid);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error recording outfit generation: $e');
      return false;
    }
  }

  // Use UserService directly
  Future<void> updateAccountTier({
    required AccountTier accountTier,
    DateTime? premiumExpiresAt,
  }) async {
    try {
      errorMessage = null;

      if (currentUser != null) {
        await userService.updateAccountTier(
          currentUser!.uid,
          accountTier,
          expiresAt: premiumExpiresAt,
        );

        // Update local state
        currentUser = currentUser!.copyWith(
          accountTier: accountTier,
          premiumExpiresAt: premiumExpiresAt,
          updatedAt: DateTime.now(),
        );

        notifyListeners();
      }
    } catch (e) {
      errorMessage = 'Failed to update account tier: $e';
      rethrow;
    }
  }

  // Use UserService directly
  Future<void> updateThemeMode(String themeMode) async {
    try {
      errorMessage = null;
      if (currentUser != null) {
        await userService.updateThemeMode(currentUser!.uid, themeMode);
        currentUser = currentUser!.copyWith(themeMode: themeMode);
      }
    } catch (e) {
      errorMessage = 'Failed to update theme: $e';
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  String get currentThemeMode => currentUser?.themeMode ?? 'light';

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    cleanup();
    super.dispose();
  }
}
