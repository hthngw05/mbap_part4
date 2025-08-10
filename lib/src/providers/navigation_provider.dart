import 'package:flutter/material.dart';

class NavigationProvider extends ChangeNotifier {
  int _pageIndex = 0;
  bool _isGeneratingOutfit = false;
  String? _lastGenerationError;

  // Getters
  int get currentIndex => _pageIndex;
  bool get isGeneratingOutfit => _isGeneratingOutfit;
  String? get lastGenerationError => _lastGenerationError;

  // Navigation history for better UX
  final List<int> _navigationHistory = [0];

  // Method to update the current page index
  void setPageIndex(int index) {
    if (_pageIndex != index) {
      // Add to history if it's not the shuffle button (index 2)
      if (index != 2 && !_navigationHistory.contains(index)) {
        _navigationHistory.add(index);
      }
      _pageIndex = index;
      _clearError();
      notifyListeners();
    }
  }

  // Navigate to loading/generation state
  void startOutfitGeneration() {
    _isGeneratingOutfit = true;
    _clearError();
    notifyListeners();
  }

  // Complete outfit generation
  void completeOutfitGeneration({bool success = true, String? error}) {
    _isGeneratingOutfit = false;
    if (!success && error != null) {
      _lastGenerationError = error;
    }
    notifyListeners();
  }

  // Navigate back to previous page
  void goBack() {
    if (_navigationHistory.length > 1) {
      _navigationHistory.removeLast();
      final previousIndex = _navigationHistory.last;
      _pageIndex = previousIndex;
      notifyListeners();
    }
  }

  // Get current page name for better UX
  String getCurrentPageName() {
    switch (_pageIndex) {
      case 0:
        return 'Home';
      case 1:
        return 'Closet';
      case 3:
        return 'Outfits';
      case 4:
        return 'Premium';
      default:
        return 'Home';
    }
  }

  // Check if user can navigate back
  bool get canGoBack => _navigationHistory.length > 1;

  // Clear any error state
  void _clearError() {
    _lastGenerationError = null;
  }

  // Reset to home
  void resetToHome() {
    _pageIndex = 0;
    _navigationHistory.clear();
    _navigationHistory.add(0);
    _isGeneratingOutfit = false;
    _clearError();
    notifyListeners();
  }

  // Get badge count for tabs (could be used for notifications)
  int? getBadgeCount(int tabIndex) {
    switch (tabIndex) {
      case 1: // Closet
        // Could return number of new items
        return null;
      case 3: // Outfits
        // Could return number of new outfits
        return null;
      default:
        return null;
    }
  }

  // Quick navigation methods
  void navigateToHome() => setPageIndex(0);
  void navigateToCloset() => setPageIndex(1);
  void navigateToOutfits() => setPageIndex(3);
  void navigateToPremium() => setPageIndex(4);

  @override
  void dispose() {
    _navigationHistory.clear();
    super.dispose();
  }
}
