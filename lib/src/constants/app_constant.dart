class AppConstants {
  // Prevent instantiation
  AppConstants._();

  // Clothing categories for closet filtering
  static const List<String> clothingCategories = [
    'All',
    'Tops',
    'Dresses',
    'Outerwears',
    'Pants',
    'Shoes',
    'Accessories',
  ];

  // Occasion categories for outfit filtering
  static const List<String> occasionCategories = [
    'All',
    'Casual',
    'Work',
    'Formal',
    'Party',
    'Sport',
  ];

  // Season categories
  static const List<String> seasonCategories = [
    'All',
    'Spring',
    'Summer',
    'Autumn',
    'Winter',
  ];

  // Get filter categories without 'All'
  static List<String> get filterCategories =>
      clothingCategories.where((cat) => cat != 'All').toList();

  static List<String> get filterOccasions =>
      occasionCategories.where((occ) => occ != 'All').toList();

  // Available colors for clothing items
  static const List<String> availableColors = [
    'Black',
    'White',
    'Grey',
    'Blue',
    'Red',
    'Green',
    'Yellow',
    'Pink',
    'Brown',
    'Navy',
    'Beige',
    'Purple',
  ];

  // Available materials for clothing items
  static const List<String> availableMaterials = [
    'Cotton',
    'Polyester',
    'Wool',
    'Silk',
    'Linen',
    'Denim',
    'Leather',
    'Synthetic',
    'Blend',
    'Other',
  ];

  // Input validation for clothing item
  static const int maxItemNameLength = 50;
  static const int minItemNameLength = 1;
  static const int maxWearCount = 999;
  static const int minWearCount = 0;

  // Image size constants
  static const int maxImageSizeMB = 5;
  static const int thumbnailSize = 150;
  static const int mediumImageSize = 300;
  static const int largeImageSize = 600;

  // Firestore collection names
  static const String clothingItemsCollection = 'clothing_items';
  static const String usersCollection = 'users';
  static const String outfitsCollection = 'outfits';

  // UI spacing
  static const double defaultPadding = 20.0;
  static const double defaultMargin = 10.0;
  static const double defaultBorderRadius = 8.0;
  static const double headerBorderRadius = 16.0;

  // Animation durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 500);
  static const Duration longAnimation = Duration(milliseconds: 800);

  // Snackbar messages
  static const String itemAddedSuccess = 'Item added successfully';
  static const String itemUpdatedSuccess = 'Changes saved successfully';
  static const String itemDeletedSuccess = 'Item deleted successfully';
  static const String itemAddedError = 'Failed to add item';
  static const String itemUpdatedError = 'Failed to save changes';
  static const String itemDeletedError = 'Failed to delete item';
  static const String nameRequiredError = 'Please enter an item name';
  static const String categoryRequiredError = 'Please select a category';
  static const String authenticationError = 'User not authenticated';

  // Sustainability tips
  static const String sustainabilityTip =
      'Sustainable materials can save water,\nenergy, and CO2 - choose wisely!';

  // Helper methods
  static List<String> get addItemCategories =>
      clothingCategories.where((cat) => cat != 'All').toList();

  static List<String> get editItemCategories => filterCategories;

  /// Check if item category matches the selected filter
  /// Handles case-insensitive matching
  static bool categoryMatches(String? itemCategory, String filterCategory) {
    if (itemCategory == null) return false;
    return itemCategory.toLowerCase() == filterCategory.toLowerCase();
  }
}
