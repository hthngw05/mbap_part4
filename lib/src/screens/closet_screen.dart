import 'dart:async';

import 'package:efit/src/constants/app_constant.dart';
import 'package:efit/src/models/clothing_item.dart';
import 'package:efit/src/providers/clothing_item_provider.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/widgets/add_item_widget.dart';
import 'package:efit/src/widgets/avatar_widget.dart';
import 'package:efit/src/widgets/item_widget.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class ClosetScreen extends StatefulWidget {
  @override
  State<ClosetScreen> createState() => _ClosetScreenState();
}

class _ClosetScreenState extends State<ClosetScreen> {
  String searchQuery = '';
  String _selectedFilter = 'All';

  // Use the constants from AppConstants
  final List<String> _filterOptions = AppConstants.clothingCategories;

  @override
  void initState() {
    super.initState();
    // Load items when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final clothingProvider = context.read<ClothingItemProvider>();

      // Load with initial filter
      clothingProvider.loadFilteredItems(category: _selectedFilter);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return Scaffold(
      body: Material(
        child: Consumer<ClothingItemProvider>(
          builder: (context, clothingProvider, child) {
            // Show loading indicator while fetching data
            if (clothingProvider.isLoading && clothingProvider.items.isEmpty) {
              return FScaffold(
                header: _buildHeader(theme),
                child: const Center(child: CircularProgressIndicator()),
              );
            }

            // Show error if there's an issue
            if (clothingProvider.error != null) {
              return FScaffold(
                header: _buildHeader(theme),
                child: _buildErrorState(theme, clothingProvider),
              );
            }

            final filteredItems = _getFilteredItems(clothingProvider);

            return FScaffold(
              header: _buildHeader(theme),
              child: RefreshIndicator(
                onRefresh: () async {
                  await clothingProvider.loadFilteredItems(
                    category: _selectedFilter,
                    searchQuery: searchQuery,
                  );
                },
                child: ListView(
                  padding: const EdgeInsets.all(10.0),
                  children: [
                    // Search bar
                    _buildSearchBar(theme, clothingProvider),
                    const SizedBox(height: 16),

                    // Filter chips
                    _buildFilterChips(theme, clothingProvider),
                    const SizedBox(height: 20),

                    // Show item count
                    if (filteredItems.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${filteredItems.length} item${filteredItems.length != 1 ? 's' : ''}' +
                                  (_selectedFilter != 'All'
                                      ? ' in $_selectedFilter'
                                      : ''),
                              style: theme.typography.sm.copyWith(
                                color: theme.colors.mutedForeground,
                              ),
                            ),
                            if (_selectedFilter != 'All' ||
                                searchQuery.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedFilter = 'All';
                                    searchQuery = '';
                                  });
                                  clothingProvider.clearAllFilters();
                                },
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

                    // Items grid or empty state
                    filteredItems.isEmpty
                        ? _buildEmptyState(theme, clothingProvider)
                        : _buildItemsGrid(
                            theme,
                            filteredItems,
                            clothingProvider,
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
          'My Closet',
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
    ClothingItemProvider clothingProvider,
  ) {
    return TextField(
      decoration: InputDecoration(
        hintText: 'Search your items...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  setState(() {
                    searchQuery = '';
                  });
                  // Clear search on server
                  clothingProvider.loadFilteredItems(
                    category: _selectedFilter,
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
        _debounceSearch(value, clothingProvider);
      },
    );
  }

  // Debounce timer for search
  Timer? _searchDebounce;

  void _debounceSearch(String query, ClothingItemProvider clothingProvider) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(Duration(milliseconds: 500), () {
      // Perform server-side search after 500ms of no typing
      clothingProvider.loadFilteredItems(
        category: _selectedFilter,
        searchQuery: query,
      );
    });
  }

  Widget _buildFilterChips(
    FThemeData theme,
    ClothingItemProvider clothingProvider,
  ) {
    return Container(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter by Category',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filterOptions.map((filter) {
                final isSelected = _selectedFilter == filter;
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedFilter = filter;
                      });

                      // Apply filter on server
                      clothingProvider.updateCategoryFilter(filter);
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

  Widget _buildErrorState(
    FThemeData theme,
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
              clothingProvider.error ?? 'Unknown error',
              style: theme.typography.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => clothingProvider.loadFilteredItems(
                category: _selectedFilter,
                searchQuery: searchQuery,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    FThemeData theme,
    ClothingItemProvider clothingProvider,
  ) {
    final hasItems = clothingProvider.itemCount > 0;
    final hasFilters = _selectedFilter != 'All' || searchQuery.isNotEmpty;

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
                ? 'No Items Match Your Search'
                : hasItems
                ? 'No Items Found'
                : 'Your Closet is Empty',
            style: theme.typography.lg.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colors.mutedForeground,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasFilters
                ? 'Try adjusting your search or filters'
                : hasItems
                ? 'Try different filters or add more items'
                : 'Add your first clothing item to get started',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              if (!hasItems) {
                // Show hint for new users
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Tap the + button above to add your first item!',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              } else {
                // Navigate to add item for existing users
                Navigator.pushNamed(context, '/add-item');
              }
            },
            icon: const Icon(Icons.add),
            label: Text(hasItems ? 'Add Item' : 'Get Started'),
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

  Widget _buildItemsGrid(
    FThemeData theme,
    List<ClothingItem> items,
    ClothingItemProvider clothingProvider,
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

        // Build rows of items
        List<Widget> rows = [];

        for (int i = 0; i < items.length; i += itemsPerRow) {
          List<Widget> rowItems = [];

          for (int j = 0; j < itemsPerRow; j++) {
            if (i + j < items.length) {
              // Add spacing between items (except for first item)
              if (j > 0) {
                rowItems.add(const SizedBox(width: 12));
              }

              // Add the item widget
              rowItems.add(
                Expanded(
                  child: ItemWidget(
                    item: items[i + j],
                    onTap: () => _navigateToEditItem(items[i + j]),
                    onWearCountTap: () => _incrementWearCount(
                      items[i + j],
                      clothingProvider,
                      theme,
                    ),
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
          if (i + itemsPerRow < items.length) {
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

  List<ClothingItem> _getFilteredItems(ClothingItemProvider clothingProvider) {
    // Since filtering is now done on the server, just return the loaded items
    return clothingProvider.items;
  }

  void _navigateToEditItem(ClothingItem item) {
    Navigator.pushNamed(context, '/edit-item', arguments: item).then((result) {
      // Refresh items if something changed
      if (result == true) {
        context.read<ClothingItemProvider>().loadFilteredItems(
          category: _selectedFilter,
          searchQuery: searchQuery,
        );
      }
    });
  }

  Future<void> _incrementWearCount(
    ClothingItem item,
    ClothingItemProvider clothingProvider,
    FThemeData theme,
  ) async {
    // Store the scaffold messenger before async operation
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    clothingProvider
        .incrementWearCount(item.id)
        .then((success) {
          if (success) {
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Updated wear count for ${item.name}! 🎉'),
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
                    const Expanded(child: Text('Failed to update wear count')),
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

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
