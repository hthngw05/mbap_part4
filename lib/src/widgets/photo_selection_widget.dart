import 'package:efit/routes.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class PhotoSelectionWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return Container(
      decoration: BoxDecoration(
        color: theme.colors.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Drag handle
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colors.mutedForeground,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Add New Item',
                  style: theme.typography.xl.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Choose how you want to add your clothing item',
                  style: theme.typography.sm.copyWith(
                    color: theme.colors.mutedForeground,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          // Options
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                _buildOptionCard(
                  context: context,
                  theme: theme,
                  icon: Icons.camera_alt,
                  title: 'Take Photo',
                  subtitle: 'Use your camera to capture the item',
                  onTap: () => _handleCameraOption(context),
                ),
                const SizedBox(height: 12),
                _buildOptionCard(
                  context: context,
                  theme: theme,
                  icon: Icons.photo_library,
                  title: 'Choose from Gallery',
                  subtitle: 'Select an existing photo from your gallery',
                  onTap: () => _handleGalleryOption(context),
                ),
                const SizedBox(height: 12),
                _buildOptionCard(
                  context: context,
                  theme: theme,
                  icon: Icons.add_circle_outline,
                  title: 'Add Without Photo',
                  subtitle: 'Create item with placeholder image',
                  onTap: () => _handleNoPhotoOption(context),
                ),
              ],
            ),
          ),

          // Cancel button
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  'Cancel',
                  style: theme.typography.base.copyWith(
                    color: theme.colors.mutedForeground,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required FThemeData theme,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.colors.muted.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: theme.colors.mutedForeground, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.typography.base.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.typography.sm.copyWith(
                      color: theme.colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: theme.colors.mutedForeground),
          ],
        ),
      ),
    );
  }

  Future<void> _handleCameraOption(BuildContext context) async {
    // Store context before any async operation
    final NavigatorState navigator = Navigator.of(context);

    // Check camera permission first
    final hasPermission = await _requestCameraPermission(context);
    if (!hasPermission) {
      return;
    }

    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );

      if (image != null) {
        // Close modal first
        navigator.pop();

        // Then navigate to add item with image path
        navigator.pushNamed(
          Routes.addItem,
          arguments: {'imagePath': image.path},
        );
      } else {
        // User cancelled camera, just close modal
        navigator.pop();
      }
    } catch (e) {
      print('Error taking photo: $e');
      // If there's an error, close modal and show error
      navigator.pop();

      // Show error using the root context
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to take photo: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    }
  }

  Future<void> _handleGalleryOption(BuildContext context) async {
    // Store context before any async operation
    final NavigatorState navigator = Navigator.of(context);

    // Check storage permission first
    final hasPermission = await _requestStoragePermission(context);
    if (!hasPermission) {
      return;
    }

    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );

      if (image != null) {
        // Close modal first
        navigator.pop();

        // Then navigate to add item with image path
        navigator.pushNamed(
          Routes.addItem,
          arguments: {'imagePath': image.path},
        );
      } else {
        // User cancelled gallery, just close modal
        navigator.pop();
      }
    } catch (e) {
      print('Error selecting image: $e');
      // If there's an error, close modal and show error
      navigator.pop();

      // Show error using the root context
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to select image: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    }
  }

  void _handleNoPhotoOption(BuildContext context) {
    // Close modal and navigate to add item without image
    Navigator.pop(context);
    Navigator.pushNamed(
      context,
      Routes.addItem,
      arguments: {'imagePath': null},
    );
  }

  Future<bool> _requestCameraPermission(BuildContext context) async {
    final status = await Permission.camera.request();

    if (status.isGranted) {
      return true;
    }

    if (!context.mounted) return false;

    if (status.isPermanentlyDenied) {
      _showPermissionDialog(context, 'Camera', 'camera');
    } else if (status.isDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Camera permission is required to take photos'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }

    return false;
  }

  Future<bool> _requestStoragePermission(BuildContext context) async {
    // For Android 13+ (API 33+), we don't need storage permission for picking images
    // The image picker handles it internally
    if (await Permission.photos.isGranted ||
        await Permission.storage.isGranted) {
      return true;
    }

    // Try photos permission first (Android 13+)
    PermissionStatus status = await Permission.photos.request();

    // If photos permission is not available (older Android), try storage
    if (!status.isGranted && !status.isLimited) {
      status = await Permission.storage.request();
    }

    if (status.isGranted || status.isLimited) {
      return true;
    }

    if (!context.mounted) return false;

    if (status.isPermanentlyDenied) {
      _showPermissionDialog(context, 'Photos', 'photos');
    } else if (status.isDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Storage permission is required to access photos',
          ),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }

    return false;
  }

  void _showPermissionDialog(
    BuildContext context,
    String permissionName,
    String permissionType,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$permissionName Permission Required'),
        content: Text(
          'Please allow access to $permissionType in Settings to add photos to your items.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }
}
