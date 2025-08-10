import 'package:efit/routes.dart';
import 'package:efit/src/models/clothing_item.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'dart:io';

class ItemWidget extends StatelessWidget {
  final ClothingItem item;
  final VoidCallback? onTap;
  final VoidCallback? onWearCountTap;

  const ItemWidget({
    Key? key,
    required this.item,
    this.onTap,
    this.onWearCountTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);

    return GestureDetector(
      onTap:
          onTap ??
          () {
            Navigator.pushNamed(context, Routes.editItem, arguments: item);
          },
      child: FCard(
        style: FCardStyle(
          contentStyle: FCardContentStyle(
            titleTextStyle: theme.typography.xl3,
            subtitleTextStyle: theme.typography.base,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20.0),
            color: theme.colors.muted,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildItemImage(theme),
            const SizedBox(height: 6),
            if (item.name.isNotEmpty) ...[
              _buildItemName(theme),
              const SizedBox(height: 6), // Reduced from 8
            ],
            _buildWearCountButton(context, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildItemImage(FThemeData theme) {
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(aspectRatio: 3 / 4, child: _buildImage()),
      ),
    );
  }

  Widget _buildImage() {
    print('imagePath for ${item.name}: ${item.imagePath}');
    // Check if we have a local image path
    if (item.imagePath != null && item.imagePath!.isNotEmpty) {
      final file = File(item.imagePath!);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _buildFallbackImage();
          },
        );
      }
    }

    // Try to load asset image as fallback
    return Image.asset(
      'assets/images/item${item.id}.png',
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return _buildPlaceholderImage();
      },
    );
  }

  Widget _buildFallbackImage() {
    // Try different asset names if the ID-based one doesn't work
    const fallbackImages = ['assets/images/default.png'];

    return Image.asset(
      fallbackImages[0],
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return _buildPlaceholderImage();
      },
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.checkroom, size: 40, color: Colors.grey[400]),
          const SizedBox(height: 4),
          Text(
            'No Image',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemName(FThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Text(
        item.name,
        style: theme.typography.sm.copyWith(fontWeight: FontWeight.w600),
        maxLines: 2, // Allow 2 lines if needed
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildWearCountButton(BuildContext context, FThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: SizedBox(
        height: 32, // Slightly taller for better touch target
        width: double.infinity,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            backgroundColor: _getWearCountColor(),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
          onPressed:
              onWearCountTap ??
              () {
                // Default behavior - navigate to edit item
                Navigator.pushNamed(context, Routes.editItem, arguments: item);
              },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${item.wearCount}',
                style: theme.typography.sm.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14, // Increased from 11 to 14
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.timeline,
                size: 16,
                color: Colors.white,
              ), // Increased from 12 to 16
            ],
          ),
        ),
      ),
    );
  }

  Color _getWearCountColor() {
    // Color based on wear frequency for better visual feedback
    if (item.wearCount == 0) {
      return Colors.grey[600]!; // Never worn
    } else if (item.wearCount <= 5) {
      return Colors.green[600]!; // Low usage - good for sustainability
    } else if (item.wearCount <= 15) {
      return Colors.orange[600]!; // Medium usage
    } else {
      return Colors.red[600]!; // High usage - favorite item
    }
  }
}
