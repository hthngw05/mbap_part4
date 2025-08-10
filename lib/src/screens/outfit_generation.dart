import 'dart:io';
import 'package:efit/src/constants/app_constant.dart';
import 'package:efit/src/models/outfit.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/providers/outfit_provider.dart';
import 'package:efit/src/providers/clothing_item_provider.dart';
import 'package:efit/src/providers/navigation_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class OutfitGenerationScreen extends StatefulWidget {
  @override
  State<OutfitGenerationScreen> createState() => _OutfitGenerationScreenState();
}

class _OutfitGenerationScreenState extends State<OutfitGenerationScreen> {
  // These are for CATEGORIZATION only, not generation
  String? selectedOccasion;
  String? selectedSeason;

  final List<String> occasions = ['Casual', 'Work', 'Formal', 'Party', 'Sport'];
  final List<String> seasons = ['Spring', 'Summer', 'Autumn', 'Winter'];

  @override
  void initState() {
    super.initState();
    // Auto-generate outfit when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _generateOutfit();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return Consumer2<OutfitProvider, ClothingItemProvider>(
      builder: (context, outfitProvider, clothingProvider, child) {
        return Scaffold(
          body: FScaffold(
            header: _buildHeader(theme, outfitProvider),
            child: _buildBody(theme, outfitProvider, clothingProvider),
          ),
        );
      },
    );
  }

  Widget _buildHeader(FThemeData theme, OutfitProvider outfitProvider) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colors.border, width: 1),
        ),
      ),
      child: FHeader.nested(
        titleAlignment: Alignment.center,
        title: Text(
          'Outfit Generator',
          style: theme.typography.xl2.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.33,
          ),
        ),
        prefixes: [
          FHeaderAction.back(
            onPress: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                context.read<NavigationProvider>().setPageIndex(
                  0,
                ); // Fallback to home
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    FThemeData theme,
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    if (outfitProvider.isGenerating) {
      return _buildGeneratingState(theme);
    }

    if (outfitProvider.error != null) {
      return _buildErrorState(theme, outfitProvider);
    }

    if (outfitProvider.currentGeneratedOutfit == null) {
      return _buildEmptyState(theme);
    }

    return _buildOutfitDisplay(theme, outfitProvider, clothingProvider);
  }

  Widget _buildGeneratingState(FThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            child: CircularProgressIndicator(
              strokeWidth: 4,
              color: theme.colors.primary,
            ),
          ),
          const SizedBox(height: AppConstants.defaultPadding),
          Text(
            'Creating your perfect outfit...',
            style: theme.typography.lg.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colors.foreground,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Analyzing colors, styles, and combinations',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(FThemeData theme, OutfitProvider outfitProvider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: theme.colors.destructive,
            ),
            const SizedBox(height: AppConstants.defaultPadding),
            Text(
              'Oops! Something went wrong',
              style: theme.typography.lg.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colors.foreground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              outfitProvider.error ?? 'Unable to generate outfit',
              style: theme.typography.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppConstants.defaultPadding),
            ElevatedButton.icon(
              onPressed: () => _generateOutfit(),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.defaultBorderRadius,
                  ),
                ),
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(FThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.checkroom_outlined,
              size: 64,
              color: theme.colors.mutedForeground,
            ),
            const SizedBox(height: AppConstants.defaultPadding),
            Text(
              'Ready to create your outfit?',
              style: theme.typography.lg.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colors.foreground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Generate a personalized outfit from your closet items',
              style: theme.typography.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppConstants.defaultPadding),
            ElevatedButton.icon(
              onPressed: () => _generateOutfit(),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.defaultBorderRadius,
                  ),
                ),
              ),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Generate Outfit'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutfitDisplay(
    FThemeData theme,
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    final outfit = outfitProvider.currentGeneratedOutfit!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.defaultPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Outfit Items Display
          _buildOutfitItemsGrid(theme, outfit),

          const SizedBox(height: AppConstants.defaultPadding),

          // Generation Reason (AI Explanation)
          if (outfit.outfit.generationReason != null)
            _buildGenerationReason(theme, outfit.outfit.generationReason!),

          const SizedBox(height: AppConstants.defaultPadding),

          // CATEGORIZATION Section (for saving, not generating)
          _buildCategorizationSection(theme),

          const SizedBox(height: AppConstants.defaultPadding),

          // Action Buttons
          _buildActionButtons(theme, outfitProvider, clothingProvider),
        ],
      ),
    );
  }

  Widget _buildOutfitItemsGrid(FThemeData theme, OutfitWithItems outfit) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colors.muted,
        borderRadius: BorderRadius.circular(AppConstants.defaultBorderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.checkroom, color: theme.colors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                outfit.outfit.name,
                style: theme.typography.lg.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colors.foreground,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            children: outfit.items.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              return Container(
                margin: EdgeInsets.only(
                  bottom: index < outfit.items.length - 1 ? 12 : 0,
                ),
                height: 80,
                child: Row(
                  children: [
                    // Image
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: theme.colors.muted.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child:
                          item.displayImageUrl != null &&
                              item.displayImageUrl!.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: kIsWeb
                                  ? _buildPlaceholderImage(theme, item)
                                  : Image.file(
                                      File(item.displayImageUrl!),
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return _buildPlaceholderImage(
                                              theme,
                                              item,
                                            );
                                          },
                                    ),
                            )
                          : _buildPlaceholderImage(theme, item),
                    ),

                    const SizedBox(width: 12),

                    // Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.name ?? 'Unknown Item',
                            style: theme.typography.base.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colors.foreground,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          if (item.category != null)
                            Text(
                              item.category!,
                              style: theme.typography.sm.copyWith(
                                color: theme.colors.mutedForeground,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (item.color != null) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: _getColorFromString(item.color!),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: theme.colors.border,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  item.color!,
                                  style: theme.typography.sm.copyWith(
                                    color: theme.colors.mutedForeground,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildGenerationReason(FThemeData theme, String reason) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colors.muted,
        borderRadius: BorderRadius.circular(AppConstants.defaultBorderRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline, color: theme.colors.primary, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              reason,
              style: theme.typography.sm.copyWith(
                color: theme.colors.foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // NEW: Categorization section (for saving purposes)
  Widget _buildCategorizationSection(FThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colors.muted,
        borderRadius: BorderRadius.circular(AppConstants.defaultBorderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.label_outline, color: theme.colors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Categorize This Outfit',
                style: theme.typography.base.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colors.foreground,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Optional: Choose categories to help organize and filter this outfit later',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
          const SizedBox(height: 16),

          // Occasion Selector
          Text(
            'Occasion',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: occasions.map((occasion) {
              final isSelected = selectedOccasion == occasion;
              return Material(
                color: Colors.transparent,
                child: FilterChip(
                  label: Text(occasion),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      selectedOccasion = selected ? occasion : null;
                    });
                  },
                  backgroundColor: theme.colors.muted,
                  selectedColor: theme.colors.primary.withOpacity(0.2),
                  checkmarkColor: theme.colors.primary,
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // Season Selector
          Text(
            'Season',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: seasons.map((season) {
              final isSelected = selectedSeason == season;
              return Material(
                color: Colors.transparent,
                child: FilterChip(
                  label: Text(season),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      selectedSeason = selected ? season : null;
                    });
                  },
                  backgroundColor: theme.colors.muted,
                  selectedColor: theme.colors.primary.withOpacity(0.2),
                  checkmarkColor: theme.colors.primary,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    FThemeData theme,
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    return Column(
      children: [
        // Regenerate Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: outfitProvider.isGenerating
                ? null
                : () => _generateOutfit(),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colors.secondary,
              foregroundColor: theme.colors.secondaryForeground,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  AppConstants.defaultBorderRadius,
                ),
              ),
            ),
            icon: outfitProvider.isGenerating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.shuffle),
            label: Text(
              outfitProvider.isGenerating
                  ? 'Generating...'
                  : 'Try Another Combination',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Save Button (Large)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: outfitProvider.isLoading
                ? null
                : () => _saveOutfit(outfitProvider),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  AppConstants.defaultBorderRadius,
                ),
              ),
            ),
            icon: outfitProvider.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.favorite, size: 20),
            label: Text(
              outfitProvider.isLoading ? 'Saving...' : 'Save This Outfit',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceholderImage(FThemeData theme, item) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colors.muted.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Icon(
          _getCategoryIcon(item.category),
          size: 24,
          color: theme.colors.mutedForeground,
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String? category) {
    switch (category?.toLowerCase()) {
      case 't-shirt':
      case 'shirt':
        return Icons.dry_cleaning;
      case 'pants':
        return Icons.checkroom;
      case 'dress':
        return Icons.woman;
      case 'skirt':
        return Icons.woman_2;
      case 'shorts':
        return Icons.man;
      case 'jacket':
        return Icons.layers;
      case 'shoes':
        return Icons.directions_run;
      case 'accessories':
        return Icons.watch;
      default:
        return Icons.checkroom_outlined;
    }
  }

  Color _getColorFromString(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'black':
        return Colors.black;
      case 'white':
        return Colors.white;
      case 'grey':
      case 'gray':
        return Colors.grey;
      case 'red':
        return Colors.red;
      case 'blue':
        return Colors.blue;
      case 'green':
        return Colors.green;
      case 'yellow':
        return Colors.yellow;
      case 'pink':
        return Colors.pink;
      case 'purple':
        return Colors.purple;
      case 'brown':
        return Colors.brown;
      case 'navy':
        return const Color(0xFF000080);
      case 'beige':
        return const Color(0xFFF5F5DC);
      default:
        return Colors.grey;
    }
  }

  // Generate outfit (ignores filter selections - pure AI)
  Future<void> _generateOutfit() async {
    final outfitProvider = context.read<OutfitProvider>();
    final clothingProvider = context.read<ClothingItemProvider>();

    // Generation ignores selectedOccasion/selectedSeason - pure AI logic
    await outfitProvider.generateOutfit(clothingProvider: clothingProvider);
  }

  // Save outfit WITH the selected categories for filtering later
  Future<void> _saveOutfit(OutfitProvider outfitProvider) async {
    final success = await outfitProvider.saveCurrentOutfit(
      occasion: selectedOccasion,
      season: selectedSeason,
    );

    if (success && mounted) {
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Outfit saved successfully!'),
          backgroundColor: context.read<ThemeProvider>().theme.colors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Navigate to outfits page
      Navigator.pop(context); // Go back to previous screen
    } else if (mounted && outfitProvider.error != null) {
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(outfitProvider.error!),
          backgroundColor: context
              .read<ThemeProvider>()
              .theme
              .colors
              .destructive,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
