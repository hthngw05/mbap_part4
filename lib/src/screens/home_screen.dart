import 'dart:math';
import 'package:efit/src/models/outfit.dart';
import 'package:efit/src/providers/clothing_item_provider.dart';
import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/providers/navigation_provider.dart';
import 'package:efit/src/providers/outfit_provider.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/widgets/add_item_widget.dart';
import 'package:efit/src/widgets/avatar_widget.dart';
import 'package:efit/src/widgets/photo_selection_widget.dart';
import 'package:efit/src/widgets/generation_status_widget.dart'; // Keep this import
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'dart:io';

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<String> sustainabilityFacts = [
    'Did you know a single T-shirt requires more than 2,000 litres of water to produce?',
    'Fast fashion produces 92 million tons of textile waste annually.',
    'Extending a garment\'s life by just 9 months reduces its environmental impact by 30%.',
    'The fashion industry produces 20% of global wastewater.',
    'Buying second-hand can reduce your fashion footprint by up to 82%.',
    'It takes 2,700 liters of water to make one cotton shirt.',
    'Washing clothes in cold water can save up to 90% of energy.',
  ];

  @override
  void initState() {
    super.initState();
    // Load data when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final outfitProvider = context.read<OutfitProvider>();
      final clothingProvider = context.read<ClothingItemProvider>();

      // Load recent outfits and items
      outfitProvider.loadFilteredOutfits(clothingProvider, occasion: 'All');
      clothingProvider.loadFilteredItems();
    });
  }

  // Fixed method to get display name from FirebaseProvider
  String _getDisplayName(FirebaseProvider firebaseProvider) {
    final userModel = firebaseProvider.userModel;
    final authUser = FirebaseAuth.instance.currentUser;

    // Priority: UserModel displayName > Firebase Auth displayName > Email prefix
    if (userModel?.displayName != null && userModel!.displayName!.isNotEmpty) {
      return userModel.displayName!;
    }
    if (authUser?.displayName != null && authUser!.displayName!.isNotEmpty) {
      return authUser.displayName!;
    }
    if (authUser?.email != null) {
      return authUser!.email!.split('@')[0];
    }
    return 'User';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return FScaffold(
      header: _buildHeader(theme),
      child: RefreshIndicator(
        onRefresh: () async {
          final outfitProvider = context.read<OutfitProvider>();
          final clothingProvider = context.read<ClothingItemProvider>();
          final firebaseProvider = context.read<FirebaseProvider>();

          await Future.wait([
            outfitProvider.loadFilteredOutfits(clothingProvider),
            clothingProvider.loadFilteredItems(),
            firebaseProvider.loadCurrentUser(), // Refresh user data too
          ]);
        },
        child: Consumer3<OutfitProvider, ClothingItemProvider, FirebaseProvider>(
          builder:
              (
                context,
                outfitProvider,
                clothingProvider,
                firebaseProvider,
                child,
              ) {
                final displayName = _getDisplayName(firebaseProvider);
                final isPremium = firebaseProvider.isPremium;

                return ListView(
                  padding: const EdgeInsets.all(16.0),
                  children: [
                    // Welcome section
                    _buildWelcomeSection(theme, displayName),
                    const SizedBox(height: 16),

                    // ✨ Generation status card for free users only
                    if (!isPremium) ...[
                      GenerationStatusWidget(
                        showUpgradeButton: true,
                        compact: false,
                      ),
                      const SizedBox(height: 24),
                    ] else ...[
                      const SizedBox(height: 8),
                    ],

                    // Quick stats cards
                    _buildStatsCards(theme, outfitProvider, clothingProvider),
                    const SizedBox(height: 24),

                    // Sustainability fact card
                    _buildSustainabilityCard(theme),
                    const SizedBox(height: 24),

                    // ✨ SIMPLIFIED: Quick actions (no generation logic here)
                    _buildQuickActions(theme),
                    const SizedBox(height: 24),

                    // Recent outfits section
                    _buildRecentOutfitsSection(
                      theme,
                      outfitProvider,
                      clothingProvider,
                    ),
                  ],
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
        prefixes: [
          Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: Image.asset(
              'assets/images/logo.png',
              width: 80,
              height: 80,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: theme.colors.muted,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.eco, color: theme.colors.primary, size: 40),
                );
              },
            ),
          ),
        ],
        suffixes: [const AddItemWidget(), AvatarWidget()],
      ),
    );
  }

  Widget _buildWelcomeSection(FThemeData theme, String displayName) {
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Good morning';
    } else if (hour < 17) {
      greeting = 'Good afternoon';
    } else {
      greeting = 'Good evening';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$greeting,',
          style: theme.typography.lg.copyWith(
            color: theme.colors.mutedForeground,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          displayName,
          style: theme.typography.xl4.copyWith(
            color: theme.colors.foreground,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsCards(
    FThemeData theme,
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            theme,
            'Items',
            '${clothingProvider.itemCount}',
            Icons.checkroom_outlined,
            theme.colors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            theme,
            'Outfits',
            '${outfitProvider.outfitCount}',
            Icons.star_outline,
            Colors.orange,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            theme,
            'This Week',
            '${_getThisWeekWears(outfitProvider)}',
            Icons.calendar_today_outlined,
            Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    FThemeData theme,
    String label,
    String value,
    IconData icon,
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colors.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: theme.typography.xl2.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colors.foreground,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.typography.xs.copyWith(
              color: theme.colors.mutedForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSustainabilityCard(FThemeData theme) {
    final random = Random();
    final fact =
        sustainabilityFacts[random.nextInt(sustainabilityFacts.length)];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.colors.primary.withOpacity(0.8), theme.colors.primary],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.colors.primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Sustainability Tip',
                    style: theme.typography.xs.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  fact,
                  style: theme.typography.base.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.eco, size: 32, color: Colors.white),
          ),
        ],
      ),
    );
  }

  // ✨ SIMPLIFIED: Quick actions (generation logic is now in BottomNav)
  Widget _buildQuickActions(FThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: theme.typography.lg.copyWith(
            color: theme.colors.foreground,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                theme,
                'Add Item',
                'Add new clothing to your closet',
                Icons.add_circle_outline,
                () => showPhotoSelectionWidget(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                theme,
                'Generate Outfit',
                'Use the shuffle button below!',
                Icons.auto_awesome,
                null, // No onTap - users should use the shuffle button
                isInfo: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(
    FThemeData theme,
    String title,
    String subtitle,
    IconData icon,
    VoidCallback? onTap, {
    bool isInfo = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isInfo
              ? theme.colors.muted.withOpacity(0.3)
              : theme.colors.muted.withOpacity(0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isInfo
                ? theme.colors.border.withOpacity(0.2)
                : theme.colors.border.withOpacity(0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isInfo
                    ? theme.colors.muted.withOpacity(0.5)
                    : theme.colors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isInfo
                    ? theme.colors.mutedForeground
                    : theme.colors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.typography.sm.copyWith(
                fontWeight: FontWeight.w600,
                color: isInfo
                    ? theme.colors.mutedForeground
                    : theme.colors.foreground,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.typography.xs.copyWith(
                color: theme.colors.mutedForeground,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentOutfitsSection(
    FThemeData theme,
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Outfits',
              style: theme.typography.lg.copyWith(
                color: theme.colors.foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (outfitProvider.outfitCount > 0)
              GestureDetector(
                onTap: () {
                  // Navigate to outfits tab which is index 3
                  Provider.of<NavigationProvider>(
                    context,
                    listen: false,
                  ).setPageIndex(3);
                },
                child: Text(
                  'View All',
                  style: theme.typography.sm.copyWith(
                    color: theme.colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _buildOutfitsGrid(theme, outfitProvider, clothingProvider),
      ],
    );
  }

  Widget _buildOutfitsGrid(
    FThemeData theme,
    OutfitProvider outfitProvider,
    ClothingItemProvider clothingProvider,
  ) {
    if (outfitProvider.isLoading && outfitProvider.outfits.isEmpty) {
      return _buildLoadingGrid(theme);
    }

    if (outfitProvider.outfits.isEmpty) {
      return _buildEmptyOutfitsState(theme);
    }

    // Show up to 4 recent outfits
    final recentOutfits = outfitProvider.outfits.take(4).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 16) / 2;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: recentOutfits.map((outfitWithItems) {
            return SizedBox(
              width: itemWidth,
              child: _buildOutfitPreviewCard(theme, outfitWithItems),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildOutfitPreviewCard(
    FThemeData theme,
    OutfitWithItems outfitWithItems,
  ) {
    final outfit = outfitWithItems.outfit;
    final items = outfitWithItems.items;

    return GestureDetector(
      onTap: () {
        Provider.of<NavigationProvider>(context, listen: false).setPageIndex(3);
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colors.border.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Outfit preview
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: theme.colors.muted.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: _buildOutfitItemsPreview(theme, items),
            ),
            const SizedBox(height: 12),

            // Outfit name
            Text(
              outfit.name,
              style: theme.typography.sm.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colors.foreground,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),

            // Occasion and wear count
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
                  const Spacer(),
                ],
                Text(
                  'Worn ${outfit.timesWorn}x',
                  style: theme.typography.xs.copyWith(
                    color: theme.colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutfitItemsPreview(FThemeData theme, List items) {
    if (items.isEmpty) {
      return Center(
        child: Icon(
          Icons.checkroom_outlined,
          size: 32,
          color: theme.colors.mutedForeground,
        ),
      );
    }

    final displayItems = items.take(4).toList();

    if (displayItems.length == 1) {
      return _buildItemPreview(theme, displayItems[0]);
    } else if (displayItems.length == 2) {
      return Row(
        children: [
          Expanded(child: _buildItemPreview(theme, displayItems[0])),
          const SizedBox(width: 4),
          Expanded(child: _buildItemPreview(theme, displayItems[1])),
        ],
      );
    } else {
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
                  const Expanded(child: SizedBox()),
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
                  const Expanded(child: SizedBox()),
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

  Widget _buildLoadingGrid(FThemeData theme) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 16) / 2;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: List.generate(4, (index) {
            return SizedBox(
              width: itemWidth,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: theme.colors.muted.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(child: CircularProgressIndicator()),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildEmptyOutfitsState(FThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.checkroom_outlined,
              size: 64,
              color: theme.colors.mutedForeground,
            ),
            const SizedBox(height: 16),
            Text(
              'No Outfits Yet',
              style: theme.typography.lg.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Use the shuffle button below to generate your first outfit!',
              style: theme.typography.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String? category) {
    switch (category?.toLowerCase()) {
      case 'tops':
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
      case 'outerwears':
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

  int _getThisWeekWears(OutfitProvider outfitProvider) {
    // This is a simplified calculation
    // In a real app, you'd track wear dates and calculate based on actual this week data
    return outfitProvider.outfits.fold(
      0,
      (sum, outfit) => sum + outfit.outfit.timesWorn,
    );
  }

  void showPhotoSelectionWidget(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => PhotoSelectionWidget(),
    );
  }
}
