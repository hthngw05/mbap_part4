import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/theme/theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

// Theme provider for managing the app's theme (dark/light mode)
// Now uses UserModel for user-specific themes + SharedPreferences as fallback
class ThemeProvider extends ChangeNotifier {
  late FThemeData _theme;
  bool _isInitialized = false;
  FirebaseProvider? _firebaseProvider;
  StreamSubscription<User?>? _authStateSubscription;

  ThemeProvider() {
    loadTheme(); // Load theme when app starts
    _listenToAuthState(); // Listen to auth state changes directly
  }

  // Listen directly to Firebase Auth state changes
  void _listenToAuthState() {
    _authStateSubscription = FirebaseAuth.instance.authStateChanges().listen((
      user,
    ) {
      if (user == null) {
        // User logged out - immediately reset to light theme
        print('Auth state changed: User logged out, resetting theme to light');
        _theme = lightTheme;
        notifyListeners();

        // Then load from local storage
        _loadLocalThemeAsync();
      }
      // If user logged in, the _onUserChanged will handle it
    });
  }

  // Set Firebase provider reference (called from app initialization)
  void setFirebaseProvider(FirebaseProvider firebaseProvider) {
    _firebaseProvider = firebaseProvider;
    // Listen to user changes and update theme accordingly
    _firebaseProvider!.addListener(_onUserChanged);
  }

  // Get current theme, if not loaded yet return light theme
  FThemeData get theme => _isInitialized ? _theme : lightTheme;

  // Called when FirebaseProvider updates (user login/logout)
  void _onUserChanged() {
    final user = _firebaseProvider?.userModel;
    if (user != null && user.themeMode != null) {
      // User is logged in and has theme preference
      final newTheme = user.themeMode == 'dark' ? darkTheme : lightTheme;
      if (_theme != newTheme) {
        _theme = newTheme;
        notifyListeners();
        print('Theme updated from user model: ${user.themeMode}');
      }
    }
    // Note: logout case is handled by _listenToAuthState() for immediate response
  }

  // Load theme from SharedPreferences (fallback when not logged in)
  Future<ThemeProvider> loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDarkMode = prefs.getBool('is_dark_mode') ?? false;
      _theme = isDarkMode ? darkTheme : lightTheme;
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      print('Error loading theme: $e');
      _theme = lightTheme;
      _isInitialized = true;
      notifyListeners();
    }
    return this;
  }

  // Set new theme and save appropriately
  void setTheme(FThemeData newTheme) async {
    _theme = newTheme;
    notifyListeners();

    final isDark = _theme.colors.brightness == Brightness.dark;
    final themeMode = isDark ? 'dark' : 'light';

    // Try to save to user model first (if logged in)
    if (_firebaseProvider?.userModel != null) {
      try {
        await _firebaseProvider!.updateThemeMode(themeMode);
        print('Theme saved to user profile: $themeMode');
      } catch (e) {
        print('Failed to save theme to user profile: $e');
        // Fallback to local storage
        _saveToLocalStorage(isDark);
      }
    } else {
      // Not logged in - save to local storage
      _saveToLocalStorage(isDark);
    }
  }

  // Save theme to local SharedPreferences
  void _saveToLocalStorage(bool isDark) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_dark_mode', isDark);
      print('Theme saved locally: ${isDark ? 'dark' : 'light'}');
    } catch (e) {
      print('Error saving theme locally: $e');
    }
  }

  // Toggle between light and dark themes
  void toggleTheme() {
    final isCurrentlyDark = _theme.colors.brightness == Brightness.dark;
    setTheme(isCurrentlyDark ? lightTheme : darkTheme);
    print('Theme toggled to ${isCurrentlyDark ? 'light' : 'dark'} mode');
  }

  // Update theme from user model (called when user data loads)
  void updateFromUserModel(String? userThemeMode) {
    if (userThemeMode != null) {
      // User is logged in with theme preference
      final newTheme = userThemeMode == 'dark' ? darkTheme : lightTheme;
      if (_theme != newTheme) {
        _theme = newTheme;
        notifyListeners();
        print('Theme updated from user model: $userThemeMode');
      }
    } else {
      // User logged out or no theme preference - reset to light and load local
      print('updateFromUserModel: User logged out, resetting to light theme');
      _theme = lightTheme;
      notifyListeners();
      _loadLocalThemeAsync();
    }
  }

  // Load theme from local storage without blocking UI
  void _loadLocalThemeAsync() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDarkMode = prefs.getBool('is_dark_mode') ?? false;
      final localTheme = isDarkMode ? darkTheme : lightTheme;

      // Only update if user is still logged out
      if (FirebaseAuth.instance.currentUser == null) {
        _theme = localTheme;
        notifyListeners();
        print(
          'Theme loaded from local storage: ${isDarkMode ? 'dark' : 'light'}',
        );
      }
    } catch (e) {
      print('Error loading local theme: $e');
    }
  }

  @override
  void dispose() {
    _firebaseProvider?.removeListener(_onUserChanged);
    _authStateSubscription?.cancel(); // Cancel auth state subscription
    super.dispose();
  }
}
