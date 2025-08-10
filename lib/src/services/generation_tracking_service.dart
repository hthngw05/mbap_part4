// lib/src/services/generation_tracker_service.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:efit/src/providers/firebase_provider.dart';

class GenerationTrackerService {
  static GenerationTrackerService? _instance;
  static GenerationTrackerService get instance =>
      _instance ??= GenerationTrackerService._();

  GenerationTrackerService._();

  /// Check if user can generate an outfit and show appropriate feedback
  Future<bool> checkAndTrackGeneration(BuildContext context) async {
    final firebaseProvider = Provider.of<FirebaseProvider>(
      context,
      listen: false,
    );

    // Check if user is premium
    final isPremium = firebaseProvider.isPremium;

    if (isPremium) {
      // Premium users have unlimited generations
      return true;
    }

    // Check if free user can generate
    if (!firebaseProvider.canGenerateOutfit) {
      _showGenerationLimitDialog(context);
      return false;
    }

    // Record the generation
    final success = await firebaseProvider.recordOutfitGeneration();
    if (!success) {
      _showErrorDialog(
        context,
        'Failed to track outfit generation. Please try again.',
      );
      return false;
    }

    // Show encouraging message for free users
    final remaining = firebaseProvider.remainingGenerations;
    if (remaining > 0) {
      _showGenerationSuccess(context, remaining);
    } else {
      _showLastGenerationUsed(context);
    }

    return true;
  }

  /// Show dialog when generation limit is reached
  void _showGenerationLimitDialog(BuildContext context) {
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
              Navigator.pushNamed(context, '/premium-screen');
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

  /// Show success message after generation
  void _showGenerationSuccess(BuildContext context, int remaining) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text('Outfit generated! $remaining generations left today'),
          ],
        ),
        backgroundColor: Colors.green.shade600,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  /// Show message when last generation is used
  void _showLastGenerationUsed(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                const Text('Last generation used!'),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Come back tomorrow or upgrade to Premium for unlimited generations.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        backgroundColor: Colors.orange.shade600,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        action: SnackBarAction(
          label: 'Upgrade',
          textColor: Colors.white,
          onPressed: () {
            Navigator.pushNamed(context, '/premium-screen');
          },
        ),
      ),
    );
  }

  /// Show error message
  void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red, size: 24),
            const SizedBox(width: 8),
            const Text('Error'),
          ],
        ),
        content: Text(message),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Get current generation status info
  GenerationStatus getGenerationStatus(BuildContext context) {
    final firebaseProvider = Provider.of<FirebaseProvider>(
      context,
      listen: false,
    );

    final isPremium = firebaseProvider.isPremium;
    final remaining = firebaseProvider.remainingGenerations;
    final canGenerate = firebaseProvider.canGenerateOutfit;
    final maxGenerations = firebaseProvider.userModel?.maxDailyGenerations ?? 3;

    return GenerationStatus(
      isPremium: isPremium,
      remaining: remaining,
      canGenerate: canGenerate,
      maxGenerations: maxGenerations,
      used: maxGenerations - remaining,
    );
  }
}

/// Data class to hold generation status information
class GenerationStatus {
  final bool isPremium;
  final int remaining;
  final bool canGenerate;
  final int maxGenerations;
  final int used;

  const GenerationStatus({
    required this.isPremium,
    required this.remaining,
    required this.canGenerate,
    required this.maxGenerations,
    required this.used,
  });

  /// Get display text for the status
  String get statusText {
    if (isPremium) return 'Unlimited';
    if (remaining == 0) return 'No generations left';
    if (remaining == 1) return '1 generation left';
    return '$remaining generations left';
  }

  /// Get color for the status
  Color get statusColor {
    if (isPremium) return Colors.purple;
    if (remaining == 0) return Colors.red;
    if (remaining <= 1) return Colors.orange;
    return Colors.green;
  }

  /// Get icon for the status
  IconData get statusIcon {
    if (isPremium) return Icons.all_inclusive;
    if (remaining == 0) return Icons.block;
    if (remaining <= 1) return Icons.warning_amber;
    return Icons.auto_awesome;
  }
}
