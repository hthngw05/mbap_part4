import 'dart:async';

import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/providers/outfit_provider.dart';
import 'package:efit/src/providers/clothing_item_provider.dart';
import 'package:efit/src/widgets/add_item_widget.dart';
import 'package:efit/src/widgets/avatar_widget.dart';
import 'package:efit/src/models/outfit.dart';
import 'package:efit/src/constants/app_constant.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'dart:io';

class OutfitScreen extends StatefulWidget {
  @override
  State<OutfitScreen> createState() => _OutfitScreenState();
}

class _OutfitScreenState extends State<OutfitScreen> {
  String searchQuery = '';

  // FIXED: Separate variables for occasion and season
  String _selectedOccasion = 'All';
  String _selectedSeason = 'All';

  // Use the constants from AppConstants
  final List<String> _filterOptionsOccasion = AppConstants.occasionCategories;
  final List<String> _filterOptionsSeason = AppConstants.seasonCategories;

  @override
  void initState() {
    super.initState();
    // Load outfits when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final outfitProvider = context.read<OutfitProvider>();
      final clothingProvider = context.read<ClothingItemProvider>();

      // Load with initial filters (both occasion and season)
      outfitProvider.loadFilteredOutfits(
        clothingProvider,
        occasion: _selectedOccasion,
        season: _selectedSeason,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return Scaffold(
      body: Material(
        child: Consumer2<OutfitProvider, ClothingItemProvider>(
          builder: (context, outfitProvider, clothingProvider, child) {
            // Show loading indicator while fetching data
            if (outfitProvider.isLoading && outfitProvider.outfits.isEmpty) {
              return FScaffold(
                header: _buildHeader(theme),
                child: const Center(child: CircularProgressIndicator()),
              );
            }

            // Show error if there's an issue
            if (outfitProvider.error != null) {
              return FScaffold(
                header: _buildHeader(theme),
                child: _buildErrorState(
                  theme,
                  outfitProvider,
                  clothingProvider,
                ),
              );
            }

            final filteredOutfits = outfitProvider.outfits;

            return FScaffold(
              header: _buildHeader(theme),
              child: RefreshIndicator(
                onRefresh: () async {
                  await outfitProvider.loadFilteredOutfits(
                    clothingProvider,
                    occasion: _selectedOccasion,
                    season: _selectedSeason,
                    searchQuery: searchQuery,
                  );
                },
                child: ListView(
                  padding: const EdgeInsets.all(10.0),
                  children: [
                    // Search bar
                    _buildSearchBar(theme, outfitProvider, clothingProvider),
                    const SizedBox(height: 16),

                    // Filter chips
                    _buildFilterChips(theme, outfitProvider, clothingProvider),
                    const SizedBox(height: 20),

                    // Show outfit count with current filters
                    if (filteredOutfits.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _buildFilterDescription(filteredOutfits.length),
                              style: theme.typography.sm.copyWith(
                                color: theme.colors.mutedForeground,
                              ),
                            ),
                            if (_hasActiveFilters())
                              GestureDetector(
                                onTap: () => _clearAllFilters(
                                  outfitProvider,
                                  clothingProvider,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colors.muted,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Clear filters',
                                        style: theme.typography.xs.copyWith(
                                          color: theme.colors.mutedForeground,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.close,
                                        size: 12,
                                        color: theme.colors.mutedForeground,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],

                    // Outfits grid or empty state
                    filteredOutfits.isEmpty
                        ? _buildEmptyState(theme, outfitProvider)
                        : _buildOutfitsGrid(
                            theme,
                            filteredOutfits,
                            outfitProvider,
                          ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(FThemeData theme) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFDADADA), width: 1.0),
        ),
      ),
      child: FHeader.nested(
        titleAlignment: Alignment.centerLeft,
        title: Text(
          'My Outfits',
          style: theme.typography.xl3.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.33,
          ),
        ),
        suffixes: [const AddItemWidget(), AvatarWidget()],
      ),
    );
  }

  Widget _buildSearchBar(
    FThemeData theme,
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    return TextField(
      decoration: InputDecoration(
        hintText: 'Search your outfits...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  setState(() {
                    searchQuery = '';
                  });
                  // Clear search and reload with current filters
                  outfitProvider.loadFilteredOutfits(
                    clothingProvider,
                    occasion: _selectedOccasion,
                    season: _selectedSeason,
                    searchQuery: '',
                  );
                },
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: theme.colors.muted,
      ),
      onChanged: (value) {
        setState(() {
          searchQuery = value;
        });

        // Debounce search to avoid too many server calls
        _debounceSearch(value, outfitProvider, clothingProvider);
      },
    );
  }

  // Debounce timer for search
  Timer? _searchDebounce;

  void _debounceSearch(
    String query,
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      // Perform server-side search with BOTH filters
      outfitProvider.loadFilteredOutfits(
        clothingProvider,
        occasion: _selectedOccasion,
        season: _selectedSeason,
        searchQuery: query,
      );
    });
  }

  Widget _buildFilterChips(
    FThemeData theme,
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    return Container(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Occasion filters
          Text(
            'Filter by Occasion',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filterOptionsOccasion.map((filter) {
                final isSelected = _selectedOccasion == filter;
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedOccasion = filter;
                      });

                      // Apply BOTH filters
                      _applyFilters(outfitProvider, clothingProvider);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? theme.colors.primary
                            : theme.colors.background,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          width: 0.5,
                          color: isSelected
                              ? theme.colors.primary
                              : theme.colors.border,
                        ),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : theme.colors.foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 16),

          // Season filters
          Text(
            'Filter by Season',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filterOptionsSeason.map((filter) {
                final isSelected = _selectedSeason == filter;
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedSeason = filter;
                      });

                      // Apply BOTH filters
                      _applyFilters(outfitProvider, clothingProvider);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? theme.colors.primary
                            : theme.colors.background,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          width: 0.5,
                          color: isSelected
                              ? theme.colors.primary
                              : theme.colors.border,
                        ),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : theme.colors.foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // FIXED: Apply both filters at the same time
  void _applyFilters(
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    outfitProvider.loadFilteredOutfits(
      clothingProvider,
      occasion: _selectedOccasion,
      season: _selectedSeason,
      searchQuery: searchQuery,
    );
  }

  // FIXED: Check if any filters are active
  bool _hasActiveFilters() {
    return _selectedOccasion != 'All' ||
        _selectedSeason != 'All' ||
        searchQuery.isNotEmpty;
  }

  // FIXED: Clear all filters
  void _clearAllFilters(
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    setState(() {
      _selectedOccasion = 'All';
      _selectedSeason = 'All';
      searchQuery = '';
    });

    outfitProvider.loadFilteredOutfits(clothingProvider);
  }

  // FIXED: Build filter description
  String _buildFilterDescription(int count) {
    List<String> activeFilters = [];

    if (_selectedOccasion != 'All') {
      activeFilters.add(_selectedOccasion);
    }

    if (_selectedSeason != 'All') {
      activeFilters.add(_selectedSeason);
    }

    String baseText = '$count outfit${count != 1 ? 's' : ''}';

    if (activeFilters.isNotEmpty) {
      return '$baseText for ${activeFilters.join(' & ')}';
    }

    return baseText;
  }

  Widget _buildErrorState(
    FThemeData theme,
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: theme.colors.destructive,
            ),
            const SizedBox(height: 16),
            Text(
              'Oops! Something went wrong',
              style: theme.typography.lg.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              outfitProvider.error ?? 'Unknown error',
              style: theme.typography.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => _applyFilters(outfitProvider, clothingProvider),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(FThemeData theme, OutfitProvider outfitProvider) {
    final hasOutfits = outfitProvider.outfitCount > 0;
    final hasFilters = _hasActiveFilters();

    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasFilters ? Icons.search_off : Icons.checkroom_outlined,
            size: 80,
            color: theme.colors.mutedForeground,
          ),
          const SizedBox(height: 16),
          Text(
            hasFilters
                ? 'No Outfits Match Your Filters'
                : hasOutfits
                ? 'No Outfits Found'
                : 'No Saved Outfits',
            style: theme.typography.lg.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colors.mutedForeground,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasFilters
                ? 'Try adjusting your search or filters'
                : hasOutfits
                ? 'Try different filters or generate new outfits'
                : 'Generate and save outfits to see them here',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pushNamed(context, '/outfit-generation');
            },
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Generate Outfit'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Keep the rest of your existing methods unchanged...
  Widget _buildOutfitsGrid(
    FThemeData theme,
    List<OutfitWithItems> outfits,
    OutfitProvider outfitProvider,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;

        // Determine number of items per row based on screen size
        int itemsPerRow;
        if (screenWidth < 360) {
          itemsPerRow = 2; // Very small screens
        } else if (screenWidth < 600) {
          itemsPerRow = 2; // Normal phones
        } else if (screenWidth < 900) {
          itemsPerRow = 3; // Large phones/small tablets
        } else {
          itemsPerRow = 4; // Large tablets/desktop
        }

        // Build rows of outfits
        List<Widget> rows = [];

        for (int i = 0; i < outfits.length; i += itemsPerRow) {
          List<Widget> rowItems = [];

          for (int j = 0; j < itemsPerRow; j++) {
            if (i + j < outfits.length) {
              // Add spacing between items (except for first item)
              if (j > 0) {
                rowItems.add(const SizedBox(width: 12));
              }

              // Add the outfit widget
              rowItems.add(
                Expanded(
                  child: _buildOutfitCard(
                    theme,
                    outfits[i + j],
                    outfitProvider,
                  ),
                ),
              );
            } else {
              // Fill empty spaces in the last row
              if (j > 0) {
                rowItems.add(const SizedBox(width: 12));
              }
              rowItems.add(const Expanded(child: SizedBox()));
            }
          }

          // Add the row
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: rowItems,
            ),
          );

          // Add spacing between rows (except for last row)
          if (i + itemsPerRow < outfits.length) {
            rows.add(const SizedBox(height: 12));
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }

  Widget _buildOutfitCard(
    FThemeData theme,
    OutfitWithItems outfitWithItems,
    OutfitProvider outfitProvider,
  ) {
    final outfit = outfitWithItems.outfit;
    final items = outfitWithItems.items;

    return GestureDetector(
      onTap: () =>
          _showOutfitDetails(context, outfitWithItems, theme, outfitProvider),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colors.border.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Outfit preview - show first few items in a grid-like layout
            Container(
              height: 120,
              padding: const EdgeInsets.all(8),
              child: _buildOutfitPreview(theme, items),
            ),

            // Outfit details
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    outfit.name,
                    style: theme.typography.base.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colors.foreground,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  // Tags row
                  if (outfit.occasion != null || outfit.season != null) ...[
                    Row(
                      children: [
                        if (outfit.occasion != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colors.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              outfit.occasion!,
                              style: theme.typography.xs.copyWith(
                                color: theme.colors.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                        if (outfit.season != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colors.muted,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              outfit.season!,
                              style: theme.typography.xs.copyWith(
                                color: theme.colors.mutedForeground,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Bottom row with wear count and action
                  Row(
                    children: [
                      // Wear count
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colors.muted.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.checkroom,
                              size: 12,
                              color: theme.colors.mutedForeground,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${outfit.timesWorn}',
                              style: theme.typography.xs.copyWith(
                                color: theme.colors.mutedForeground,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),

                      // Quick action button
                      GestureDetector(
                        onTap: () => _markAsWorn(outfitProvider, outfit, theme),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: theme.colors.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.add,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutfitPreview(FThemeData theme, List items) {
    if (items.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: theme.colors.muted.withOpacity(0.3),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          Icons.checkroom_outlined,
          size: 32,
          color: theme.colors.mutedForeground,
        ),
      );
    }

    // Show up to 4 items in a 2x2 grid
    final displayItems = items.take(4).toList();

    if (displayItems.length == 1) {
      // Single item - full preview
      return _buildItemPreview(theme, displayItems[0]);
    } else if (displayItems.length == 2) {
      // Two items - side by side
      return Row(
        children: [
          Expanded(child: _buildItemPreview(theme, displayItems[0])),
          const SizedBox(width: 4),
          Expanded(child: _buildItemPreview(theme, displayItems[1])),
        ],
      );
    } else {
      // 3 or 4 items - 2x2 grid
      return Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: _buildItemPreview(theme, displayItems[0])),
                const SizedBox(width: 4),
                Expanded(child: _buildItemPreview(theme, displayItems[1])),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Row(
              children: [
                if (displayItems.length > 2)
                  Expanded(child: _buildItemPreview(theme, displayItems[2]))
                else
                  Expanded(child: Container()),
                const SizedBox(width: 4),
                if (displayItems.length > 3)
                  Expanded(child: _buildItemPreview(theme, displayItems[3]))
                else if (items.length > 4)
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.colors.muted.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          '+${items.length - 3}',
                          style: theme.typography.xs.copyWith(
                            color: theme.colors.mutedForeground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(child: Container()),
              ],
            ),
          ),
        ],
      );
    }
  }

  Widget _buildItemPreview(FThemeData theme, item) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colors.muted.withOpacity(0.3),
        borderRadius: BorderRadius.circular(6),
      ),
      child: item.displayImageUrl != null && item.displayImageUrl!.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: kIsWeb
                  ? Icon(
                      _getCategoryIcon(item.category),
                      size: 20,
                      color: theme.colors.mutedForeground,
                    )
                  : Image.file(
                      File(item.displayImageUrl!),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          _getCategoryIcon(item.category),
                          size: 20,
                          color: theme.colors.mutedForeground,
                        );
                      },
                    ),
            )
          : Icon(
              _getCategoryIcon(item.category),
              size: 20,
              color: theme.colors.mutedForeground,
            ),
    );
  }

  void _markAsWorn(
    OutfitProvider outfitProvider,
    Outfit outfit,
    FThemeData theme,
  ) {
    // Store the scaffold messenger before async operation
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    outfitProvider
        .wearOutfit(outfit.id!)
        .then((success) {
          if (success) {
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Marked "${outfit.name}" as worn! 🎉'),
                    ),
                  ],
                ),
                backgroundColor: theme.colors.primary,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
              ),
            );
          } else {
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.error, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('Failed to update outfit')),
                  ],
                ),
                backgroundColor: theme.colors.destructive,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        })
        .catchError((error) {
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Error: ${error.toString()}')),
                ],
              ),
              backgroundColor: theme.colors.destructive,
              behavior: SnackBarBehavior.floating,
            ),
          );
        });
  }

  void _showOutfitDetails(
    BuildContext context,
    OutfitWithItems outfitWithItems,
    FThemeData theme,
    OutfitProvider outfitProvider,
  ) {
    // Simple detail modal for now
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _buildDetailModal(outfitWithItems, theme, outfitProvider),
    );
  }

  // Keep your existing detail modal and other helper methods...
  Widget _buildDetailModal(
    OutfitWithItems outfitWithItems,
    FThemeData theme,
    OutfitProvider outfitProvider,
  ) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colors.muted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              outfitWithItems.outfit.name,
                              style: theme.typography.xl.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                            style: IconButton.styleFrom(
                              backgroundColor: theme.colors.muted.withOpacity(
                                0.5,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Stats
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              'Times Worn',
                              '${outfitWithItems.outfit.timesWorn}',
                              Icons.checkroom,
                              theme,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildStatCard(
                              'Items',
                              '${outfitWithItems.items.length}',
                              Icons.inventory,
                              theme,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Items list
                      Text(
                        'Items (${outfitWithItems.items.length})',
                        style: theme.typography.base.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Items list
                      ...outfitWithItems.items
                          .map(
                            (item) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.colors.muted.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: theme.colors.muted,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child:
                                        item.displayImageUrl != null &&
                                            item.displayImageUrl!.isNotEmpty
                                        ? ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            child: kIsWeb
                                                ? Icon(
                                                    _getCategoryIcon(
                                                      item.category,
                                                    ),
                                                    size: 20,
                                                    color: theme
                                                        .colors
                                                        .mutedForeground,
                                                  )
                                                : Image.file(
                                                    File(item.displayImageUrl!),
                                                    fit: BoxFit.cover,
                                                    errorBuilder:
                                                        (
                                                          context,
                                                          error,
                                                          stackTrace,
                                                        ) {
                                                          return Icon(
                                                            _getCategoryIcon(
                                                              item.category,
                                                            ),
                                                            size: 20,
                                                            color: theme
                                                                .colors
                                                                .mutedForeground,
                                                          );
                                                        },
                                                  ),
                                          )
                                        : Icon(
                                            _getCategoryIcon(item.category),
                                            size: 20,
                                            color: theme.colors.mutedForeground,
                                          ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name ?? 'Unknown Item',
                                          style: theme.typography.sm.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (item.category != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            item.category!,
                                            style: theme.typography.xs.copyWith(
                                              color:
                                                  theme.colors.mutedForeground,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),

                      const SizedBox(height: 20),

                      // AI explanation
                      if (outfitWithItems.outfit.generationReason != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colors.muted.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.lightbulb_outline,
                                color: theme.colors.primary,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  outfitWithItems.outfit.generationReason!,
                                  style: theme.typography.sm,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                // Store the scaffold messenger and navigator before async operations
                                final scaffoldMessenger = ScaffoldMessenger.of(
                                  context,
                                );
                                final navigator = Navigator.of(context);

                                // Close modal first
                                navigator.pop();

                                // Then mark as worn
                                try {
                                  final success = await outfitProvider
                                      .wearOutfit(outfitWithItems.outfit.id!);

                                  if (success) {
                                    scaffoldMessenger.showSnackBar(
                                      SnackBar(
                                        content: Row(
                                          children: [
                                            Icon(
                                              Icons.check_circle,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                'Marked "${outfitWithItems.outfit.name}" as worn! 🎉',
                                              ),
                                            ),
                                          ],
                                        ),
                                        backgroundColor: theme.colors.primary,
                                        behavior: SnackBarBehavior.floating,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  } else {
                                    scaffoldMessenger.showSnackBar(
                                      SnackBar(
                                        content: Row(
                                          children: [
                                            Icon(
                                              Icons.error,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            const Expanded(
                                              child: Text(
                                                'Failed to update outfit',
                                              ),
                                            ),
                                          ],
                                        ),
                                        backgroundColor:
                                            theme.colors.destructive,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  scaffoldMessenger.showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          Icon(
                                            Icons.error,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Error: ${e.toString()}',
                                            ),
                                          ),
                                        ],
                                      ),
                                      backgroundColor: theme.colors.destructive,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.checkroom),
                              label: const Text('Wear Today'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              _showDeleteConfirmation(
                                outfitWithItems.outfit,
                                outfitProvider,
                                theme,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colors.destructive,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.all(12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    FThemeData theme,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colors.muted.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: theme.colors.primary, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.typography.base.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colors.foreground,
            ),
          ),
          Text(
            label,
            style: theme.typography.xs.copyWith(
              color: theme.colors.mutedForeground,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(
    Outfit outfit,
    OutfitProvider outfitProvider,
    FThemeData theme,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Outfit'),
        content: Text('Are you sure you want to delete "${outfit.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Close dialog first
              Navigator.of(dialogContext).pop();

              // Store the scaffold messenger before async operation
              final scaffoldMessenger = ScaffoldMessenger.of(context);

              try {
                final success = await outfitProvider.deleteOutfit(outfit.id!);

                if (success) {
                  // Use the stored scaffold messenger
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text('Outfit deleted successfully'),
                          ),
                        ],
                      ),
                      backgroundColor: theme.colors.destructive,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } else {
                  // Show error message
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          Icon(Icons.error, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text('Failed to delete outfit'),
                          ),
                        ],
                      ),
                      backgroundColor: theme.colors.destructive,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                // Handle any errors that might occur
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(Icons.error, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Error: ${e.toString()}')),
                      ],
                    ),
                    backgroundColor: theme.colors.destructive,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colors.destructive,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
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

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
