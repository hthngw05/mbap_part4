import 'package:efit/routes.dart';
import 'package:efit/src/providers/navigation_provider.dart';
import 'package:efit/src/providers/outfit_provider.dart';
import 'package:efit/src/providers/clothing_item_provider.dart';
import 'package:efit/src/providers/firebase_provider.dart'; // Add this import
import 'package:efit/src/services/generation_tracking_service.dart';
import 'package:efit/src/widgets/loading_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class BottomNav extends StatelessWidget {
  // ✨ NEW: Check if user can generate outfits
  bool _canUserGenerate(BuildContext context) {
    final firebaseProvider = Provider.of<FirebaseProvider>(
      context,
      listen: false,
    );

    // Premium users can always generate
    if (firebaseProvider.isPremium) {
      return true;
    }

    // Free users must have remaining generations
    return firebaseProvider.canGenerateOutfit;
  }

  // ✨ NEW: Get generation status for UI
  GenerationStatus _getGenerationStatus(BuildContext context) {
    return GenerationTrackerService.instance.getGenerationStatus(context);
  }

  // ✨ UPDATED: Handle outfit generation with limits
  Future<void> _handleOutfitGeneration(BuildContext context) async {
    final navigationProvider = context.read<NavigationProvider>();
    final outfitProvider = context.read<OutfitProvider>();
    final clothingProvider = context.read<ClothingItemProvider>();

    // Haptic feedback for button press
    HapticFeedback.mediumImpact();

    // ✨ NEW: Check generation limits first
    final canGenerate = await GenerationTrackerService.instance
        .checkAndTrackGeneration(context);

    if (!canGenerate) {
      // User hit limit - tracker service already showed appropriate dialog
      return;
    }

    // Check if user has enough items
    if (clothingProvider.itemCount < 2) {
      _showInsufficientItemsDialog(context);
      return;
    }

    // Start generation state
    navigationProvider.startOutfitGeneration();

    // Show loading overlay
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => LoadingOverlay(
        message: 'Creating your perfect outfit...',
        onCancel: () {
          overlayEntry.remove();
          navigationProvider.completeOutfitGeneration(success: false);
        },
      ),
    );

    overlay.insert(overlayEntry);

    try {
      // Generate outfit
      final generatedOutfit = await outfitProvider.generateOutfit(
        clothingProvider: clothingProvider,
      );

      // Remove loading overlay
      overlayEntry.remove();

      if (generatedOutfit != null) {
        // Success - navigate to outfit generation screen
        navigationProvider.completeOutfitGeneration(success: true);

        if (context.mounted) {
          Navigator.of(context).pushNamed(Routes.outfitGeneration);
        }
      } else {
        // Failed to generate
        navigationProvider.completeOutfitGeneration(
          success: false,
          error: 'Unable to create outfit with current items',
        );

        if (context.mounted) {
          _showGenerationErrorDialog(
            context,
            'Unable to create outfit with your current items. Try adding more variety to your closet!',
          );
        }
      }
    } catch (e) {
      // Remove loading overlay on error
      overlayEntry.remove();

      navigationProvider.completeOutfitGeneration(
        success: false,
        error: e.toString(),
      );

      if (context.mounted) {
        _showGenerationErrorDialog(
          context,
          'Something went wrong while generating your outfit. Please try again.',
        );
      }
    }
  }

  void _showInsufficientItemsDialog(BuildContext context) {
    final theme = FTheme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.info_outline, color: theme.colors.primary),
            const SizedBox(width: 8),
            const Text('Need More Items'),
          ],
        ),
        content: const Text(
          'You need at least 2 clothing items to generate an outfit. Add more items to your closet first!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushNamed('/add-item');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Add Items'),
          ),
        ],
      ),
    );
  }

  void _showGenerationErrorDialog(BuildContext context, String message) {
    final theme = FTheme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.error_outline, color: theme.colors.destructive),
            const SizedBox(width: 8),
            const Text('Generation Failed'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _handleOutfitGeneration(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);

    return Consumer2<NavigationProvider, FirebaseProvider>(
      builder: (context, navigationProvider, firebaseProvider, child) {
        // ✨ NEW: Get generation status
        final canGenerate = _canUserGenerate(context);
        final status = _getGenerationStatus(context);

        return Container(
          decoration: BoxDecoration(
            color: theme.colors.background,
            border: Border(
              top: BorderSide(
                color: theme.colors.border.withOpacity(0.3),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: FBottomNavigationBar(
            index: navigationProvider.currentIndex,
            onChange: (index) {
              if (index == 2) {
                // ✨ UPDATED: Shuffle button with generation limits
                if (canGenerate) {
                  _handleOutfitGeneration(context);
                } else {
                  // Show limit reached feedback
                  HapticFeedback.mediumImpact();
                  _showGenerationLimitDialog(context, status);
                }
              } else {
                // Regular navigation
                navigationProvider.setPageIndex(index);
                HapticFeedback.selectionClick();
              }
            },
            children: [
              FBottomNavigationBarItem(
                icon: _buildNavIcon(
                  Icons.home_outlined,
                  Icons.home,
                  0,
                  navigationProvider.currentIndex,
                  theme,
                ),
                label: Text(
                  'Home',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: navigationProvider.currentIndex == 0
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: navigationProvider.currentIndex == 0
                        ? theme.colors.primary
                        : theme.colors.mutedForeground,
                  ),
                ),
              ),
              FBottomNavigationBarItem(
                icon: _buildNavIcon(
                  Icons.checkroom_outlined,
                  Icons.checkroom,
                  1,
                  navigationProvider.currentIndex,
                  theme,
                ),
                label: Text(
                  'Closet',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: navigationProvider.currentIndex == 1
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: navigationProvider.currentIndex == 1
                        ? theme.colors.primary
                        : theme.colors.mutedForeground,
                  ),
                ),
              ),
              FBottomNavigationBarItem(
                icon: _buildShuffleButton(
                  theme,
                  navigationProvider.isGeneratingOutfit,
                  canGenerate,
                  status,
                ),
                label: const Text(''),
              ),
              FBottomNavigationBarItem(
                icon: _buildNavIcon(
                  Icons.star_outline,
                  Icons.star,
                  3,
                  navigationProvider.currentIndex,
                  theme,
                ),
                label: Text(
                  'Outfits',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: navigationProvider.currentIndex == 3
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: navigationProvider.currentIndex == 3
                        ? theme.colors.primary
                        : theme.colors.mutedForeground,
                  ),
                ),
              ),
              FBottomNavigationBarItem(
                icon: _buildNavIcon(
                  Icons.diamond_outlined,
                  Icons.diamond,
                  4,
                  navigationProvider.currentIndex,
                  theme,
                ),
                label: Text(
                  'Premium',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: navigationProvider.currentIndex == 4
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: navigationProvider.currentIndex == 4
                        ? theme.colors.primary
                        : theme.colors.mutedForeground,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ✨ NEW: Show generation limit dialog
  void _showGenerationLimitDialog(
    BuildContext context,
    GenerationStatus status,
  ) {
    final theme = FTheme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.block, color: Colors.red, size: 24),
            const SizedBox(width: 8),
            const Text('Generation Limit Reached'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You\'ve used all your daily outfit generations! 🎨\n\n'
              'Free users can generate 3 outfits per day. Come back tomorrow '
              'or upgrade to Premium for unlimited generations.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.star, color: Colors.blue.shade600, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Premium: Unlimited outfit generations',
                      style: TextStyle(
                        color: Colors.blue.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Maybe Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to premium tab
              context.read<NavigationProvider>().setPageIndex(4);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade600,
              foregroundColor: Colors.white,
            ),
            child: const Text('Upgrade Now'),
          ),
        ],
      ),
    );
  }

  Widget _buildNavIcon(
    IconData outlineIcon,
    IconData filledIcon,
    int index,
    int currentIndex,
    FThemeData theme,
  ) {
    final isSelected = currentIndex == index;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isSelected
            ? theme.colors.primary.withOpacity(0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        isSelected ? filledIcon : outlineIcon,
        size: 24,
        color: isSelected ? theme.colors.primary : theme.colors.mutedForeground,
      ),
    );
  }

  // ✨ UPDATED: Shuffle button with generation status
  Widget _buildShuffleButton(
    FThemeData theme,
    bool isGenerating,
    bool canGenerate,
    GenerationStatus status,
  ) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: canGenerate
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      theme.colors.primary,
                      theme.colors.primary.withOpacity(0.8),
                    ],
                  )
                : null,
            color: !canGenerate ? theme.colors.muted : null,
            shape: BoxShape.circle,
            boxShadow: canGenerate
                ? [
                    BoxShadow(
                      color: theme.colors.primary.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: isGenerating
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        theme.colors.primaryForeground,
                      ),
                    ),
                  )
                : Icon(
                    canGenerate ? Icons.shuffle : Icons.block,
                    size: 24,
                    color: canGenerate
                        ? theme.colors.primaryForeground
                        : theme.colors.mutedForeground,
                  ),
          ),
        ),

        // ✨ NEW: Generation count badge for free users
        if (!status.isPremium && canGenerate)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              width: 20,
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: status.remaining <= 1 ? Colors.orange : Colors.green,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                status.remaining.toString(),
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}
