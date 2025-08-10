import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class ImagePickerService {
  final ImagePicker _picker = ImagePicker();

  Future<XFile?> pickImageFromGallery() async {
    try {
      // Check and request gallery permissions
      bool hasPermission = await _checkAndRequestGalleryPermission();

      if (!hasPermission) {
        print('Gallery permission denied');
        return null;
      }

      // Pick image from gallery
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );

      return image;
    } catch (e) {
      print('Error picking image from gallery: $e');
      return null;
    }
  }

  Future<bool> _checkAndRequestGalleryPermission() async {
    if (Platform.isAndroid) {
      // Try requesting photos permission first (Android 13+)
      PermissionStatus status = await Permission.photos.request();

      // If photos permission is not available, fall back to storage permission
      if (!status.isGranted && !status.isLimited) {
        status = await Permission.storage.request();
      }

      return status.isGranted || status.isLimited;
    } else if (Platform.isIOS) {
      final status = await Permission.photos.request();
      return status.isGranted || status.isLimited;
    }

    return true; // Default to true for other platforms
  }

  Future<XFile?> takePhoto() async {
    try {
      // Request camera permission
      final cameraStatus = await Permission.camera.request();

      if (!cameraStatus.isGranted) {
        print('Camera permission denied');
        return null;
      }

      // Take photo
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );

      return photo;
    } catch (e) {
      print('Error taking photo: $e');
      return null;
    }
  }

  // Show dialog when permission is permanently denied
  static Future<void> showPermissionDeniedDialog(BuildContext context) async {
    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Permission Required'),
        content: const Text(
          'This app needs photo access to add clothing items. '
          'Please enable it in your device settings.',
        ),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          TextButton(
            child: const Text('Open Settings'),
            onPressed: () {
              Navigator.of(context).pop();
              openAppSettings(); // Opens app settings
            },
          ),
        ],
      ),
    );
  }
}
