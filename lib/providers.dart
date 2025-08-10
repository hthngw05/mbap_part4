import 'package:efit/src/providers/clothing_item_provider.dart';
import 'package:efit/src/providers/navigation_provider.dart';
import 'package:efit/src/providers/outfit_provider.dart';
import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

/// Manages all app providers and their dependencies
/// This centralizes provider setup to avoid circular dependencies
class Providers {
  static List<SingleChildWidget> getProviders() {
    return [
      // Navigation setup
      ChangeNotifierProvider<NavigationProvider>(
        create: (_) => NavigationProvider(),
      ),

      // Handle auth and user data from Firebase
      ChangeNotifierProvider<FirebaseProvider>(
        create: (_) => FirebaseProvider(),
      ),

      // Theme nsync with user preferences from Firebase
      ChangeNotifierProxyProvider<FirebaseProvider, ThemeProvider>(
        create: (_) => ThemeProvider(),
        update: (context, firebaseProvider, themeProvider) {
          // Connect ThemeProvider to FirebaseProvider when it updates
          if (themeProvider != null) {
            themeProvider.setFirebaseProvider(firebaseProvider);

            // Update theme based on current user
            final user = firebaseProvider.userModel;
            if (user?.themeMode != null) {
              // Apply saved theme preference (default light)
              themeProvider.updateFromUserModel(user!.themeMode);
            } else if (user == null) {
              // Reset to default theme when log out
              themeProvider.updateFromUserModel(null);
            }
          }
          return themeProvider ?? ThemeProvider();
        },
      ),

      // Manages user's clothing items
      ChangeNotifierProvider<ClothingItemProvider>(
        create: (_) => ClothingItemProvider(),
      ),

      // Outfit generation depends on clothing items being available
      ChangeNotifierProxyProvider<ClothingItemProvider, OutfitProvider>(
        create: (_) => OutfitProvider(),
        update: (_, clothingProvider, outfitProvider) {
          // OutfitProvider can access clothing items through the provider
          return outfitProvider ?? OutfitProvider();
        },
      ),
    ];
  }
}
