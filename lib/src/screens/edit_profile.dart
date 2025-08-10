import 'package:efit/src/constants/app_constant.dart';
import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/services/image_picker_service.dart';
import 'package:efit/src/widgets/alert.dart';
import 'package:efit/theme/text_field_style.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';

class EditProfile extends StatefulWidget {
  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController usernameController = TextEditingController();
  final ImagePickerService _imagePickerService = ImagePickerService();

  bool isLoading = false;
  bool showAlert = false;
  bool isUploadingImage = false;
  String? _imageKey; // For forcing image refresh

  XFile? selectedImage;

  // Alert visuals
  String alertTitle = '';
  String alertMessage = '';
  Color alertColor = Colors.green.shade100;
  Color borderColor = Colors.green;
  Color textColor = Colors.black;
  IconData alertIcon = FIcons.check;

  @override
  void initState() {
    super.initState();
    _imageKey = DateTime.now().millisecondsSinceEpoch.toString();
    _loadUserData();
  }

  @override
  void dispose() {
    usernameController.dispose();
    super.dispose();
  }

  // Load user data from UserModel first, then Firebase Auth
  void _loadUserData() {
    final firebaseProvider = Provider.of<FirebaseProvider>(
      context,
      listen: false,
    );
    final userModel = firebaseProvider.userModel;
    final authUser = FirebaseAuth.instance.currentUser;

    String username = '';
    if (userModel?.displayName != null && userModel!.displayName!.isNotEmpty) {
      username = userModel.displayName!;
    } else if (authUser?.displayName != null &&
        authUser!.displayName!.isNotEmpty) {
      username = authUser.displayName!;
    } else if (authUser?.email != null) {
      username = authUser!.email!.split('@')[0];
    }

    usernameController.text = username;
    print('Loaded username: $username');
  }

  void showAlertDialog({
    required String title,
    required String message,
    required bool isError,
  }) {
    setState(() {
      alertTitle = title;
      alertMessage = message;
      alertColor = isError ? Colors.red.shade100 : Colors.green.shade100;
      borderColor = isError ? Colors.red : Colors.green;
      textColor = Colors.black;
      alertIcon = isError ? FIcons.info : FIcons.check;
      showAlert = true;
    });
    Future.delayed(AppConstants.mediumAnimation * 6, () {
      if (!mounted) return;
      setState(() {
        showAlert = false;
      });
    });
  }

  Future<void> _showImagePickerOptions() async {
    final theme = context.read<ThemeProvider>().theme;
    final firebaseProvider = context.read<FirebaseProvider>();

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.colors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.headerBorderRadius),
        ),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.defaultPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: AppConstants.defaultPadding),
              Text(
                'Profile Picture',
                style: theme.typography.lg.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colors.foreground,
                ),
              ),
              const SizedBox(height: AppConstants.defaultPadding),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildImagePickerOption(
                    theme: theme,
                    icon: FIcons.camera,
                    label: 'Camera',
                    onTap: () async {
                      Navigator.pop(context);
                      await _takePhoto();
                    },
                  ),
                  _buildImagePickerOption(
                    theme: theme,
                    icon: FIcons.image,
                    label: 'Gallery',
                    onTap: () async {
                      Navigator.pop(context);
                      await _pickFromGallery();
                    },
                  ),
                  if (firebaseProvider.profilePictureData != null)
                    _buildImagePickerOption(
                      theme: theme,
                      icon: FIcons.trash2,
                      label: 'Remove',
                      onTap: () async {
                        Navigator.pop(context);
                        await _removeProfilePicture();
                      },
                      isDestructive: true,
                    ),
                ],
              ),
              const SizedBox(height: AppConstants.defaultPadding),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colors.muted.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(
                    AppConstants.defaultBorderRadius,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      FIcons.info,
                      size: 16,
                      color: theme.colors.mutedForeground,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'For best results, choose images smaller than 500KB',
                        style: theme.typography.xs.copyWith(
                          color: theme.colors.mutedForeground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePickerOption({
    required FThemeData theme,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isDestructive
              ? theme.colors.destructive.withOpacity(0.1)
              : theme.colors.muted,
          borderRadius: BorderRadius.circular(AppConstants.defaultBorderRadius),
          border: Border.all(
            color: isDestructive
                ? theme.colors.destructive.withOpacity(0.3)
                : theme.colors.border,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isDestructive
                  ? theme.colors.destructive
                  : theme.colors.foreground,
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: theme.typography.xs.copyWith(
                color: isDestructive
                    ? theme.colors.destructive
                    : theme.colors.foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _takePhoto() async {
    try {
      setState(() => isUploadingImage = true);

      final XFile? photo = await _imagePickerService.takePhoto();
      if (photo != null) {
        await _uploadProfilePicture(photo);
      }
    } catch (e) {
      showAlertDialog(
        title: 'Error',
        message: e.toString().contains('too large')
            ? 'Image is too large. Please choose a smaller image.'
            : 'Failed to take photo. Please try again.',
        isError: true,
      );
    } finally {
      setState(() => isUploadingImage = false);
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      setState(() => isUploadingImage = true);

      final XFile? image = await _imagePickerService.pickImageFromGallery();
      if (image != null) {
        await _uploadProfilePicture(image);
      }
    } catch (e) {
      showAlertDialog(
        title: 'Error',
        message: e.toString().contains('too large')
            ? 'Image is too large. Please choose a smaller image.'
            : 'Failed to pick image from gallery. Please try again.',
        isError: true,
      );
    } finally {
      setState(() => isUploadingImage = false);
    }
  }

  Future<void> _uploadProfilePicture(XFile imageFile) async {
    final firebaseProvider = Provider.of<FirebaseProvider>(
      context,
      listen: false,
    );
    try {
      await firebaseProvider.updateProfilePicture(imageFile);

      setState(() {
        selectedImage = imageFile;
        _imageKey = DateTime.now().millisecondsSinceEpoch
            .toString(); // Force refresh
      });

      showAlertDialog(
        title: 'Success',
        message: 'Profile picture updated successfully.',
        isError: false,
      );
    } catch (e) {
      showAlertDialog(
        title: 'Error',
        message:
            firebaseProvider.errorMessage ??
            'Failed to update profile picture.',
        isError: true,
      );
    }
  }

  Future<void> _removeProfilePicture() async {
    try {
      setState(() => isUploadingImage = true);

      final firebaseProvider = Provider.of<FirebaseProvider>(
        context,
        listen: false,
      );
      await firebaseProvider.removeProfilePicture();

      setState(() {
        selectedImage = null;
        _imageKey = DateTime.now().millisecondsSinceEpoch
            .toString(); // Force refresh
      });

      showAlertDialog(
        title: 'Success',
        message: 'Profile picture removed successfully.',
        isError: false,
      );
    } catch (e) {
      showAlertDialog(
        title: 'Error',
        message: 'Failed to remove profile picture. Please try again.',
        isError: true,
      );
    } finally {
      setState(() => isUploadingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().theme;

    return Consumer<FirebaseProvider>(
      builder: (context, firebaseProvider, child) {
        return FScaffold(
          header: _buildHeader(theme),
          child: Material(
            color: theme.colors.background,
            child: Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(AppConstants.defaultPadding),
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (showAlert) ...[
                          Alert(
                            title: alertTitle,
                            message: alertMessage,
                            backgroundColor: alertColor,
                            borderColor: borderColor,
                            iconColor: textColor,
                            textColor: textColor,
                            icon: alertIcon,
                            onDismiss: () => setState(() => showAlert = false),
                          ),
                          const SizedBox(height: AppConstants.defaultPadding),
                        ],
                        _buildProfilePicture(theme),
                        const SizedBox(
                          height: AppConstants.defaultPadding * 1.6,
                        ),
                        _buildUsernameField(theme),
                        const SizedBox(
                          height: AppConstants.defaultPadding * 1.6,
                        ),
                        _buildSaveButton(),
                      ],
                    ),
                  ),
                ),
                if (isLoading || isUploadingImage) _buildLoadingOverlay(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(FThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: theme.colors.border, width: 1.0),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.defaultPadding * 0.8,
          ),
          child: FHeader.nested(
            titleAlignment: Alignment.center,
            title: Text(
              'Edit Profile',
              style: theme.typography.xl.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.33,
                color: theme.colors.foreground,
              ),
            ),
            prefixes: [
              FHeaderAction.back(onPress: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfilePicture(FThemeData theme) {
    return Consumer<FirebaseProvider>(
      builder: (context, firebaseProvider, child) {
        final profileData = firebaseProvider.profilePictureData;
        final hasProfilePicture = profileData != null && profileData.isNotEmpty;
        final user = FirebaseAuth.instance.currentUser;

        return GestureDetector(
          onTap: _showImagePickerOptions,
          child: Stack(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colors.border, width: 2),
                ),
                child: ClipOval(
                  child: _buildProfileImageContent(
                    theme,
                    hasProfilePicture,
                    profileData,
                    user,
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 5,
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.colors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.colors.background,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Icon(
                      FIcons.camera,
                      size: 16,
                      color: theme.colors.primaryForeground,
                    ),
                  ),
                ),
              ),
              if (isUploadingImage)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.5),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileImageContent(
    FThemeData theme,
    bool hasProfilePicture,
    String? profileData,
    User? user,
  ) {
    // If we have profile data from Firebase, show it
    if (hasProfilePicture && profileData!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(profileData.split(',')[1]),
          key: Key('profile_${_imageKey}'), // Use unique key to force refresh
          fit: BoxFit.cover,
          gaplessPlayback: false,
          errorBuilder: (context, error, stackTrace) {
            return _buildDefaultAvatarWithInitials(theme, user);
          },
        );
      } catch (e) {
        return _buildDefaultAvatarWithInitials(theme, user);
      }
    }

    // If we have a selected local image, show it
    if (selectedImage != null) {
      return Image.file(
        File(selectedImage!.path),
        key: Key('selected_${_imageKey}'),
        fit: BoxFit.cover,
        gaplessPlayback: false,
        errorBuilder: (context, error, stackTrace) {
          return _buildDefaultAvatarWithInitials(theme, user);
        },
      );
    }

    // Default avatar with initials
    return _buildDefaultAvatarWithInitials(theme, user);
  }

  Widget _buildDefaultAvatarWithInitials(FThemeData theme, User? user) {
    return Container(
      key: Key('default_${_imageKey}'),
      width: 120,
      height: 120,
      color: theme.colors.primary,
      child: Center(
        child: Text(
          _getInitials(user?.displayName ?? user?.email ?? 'User'),
          style: theme.typography.xl.copyWith(
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontSize: 32,
          ),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final words = name.trim().split(' ');
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    } else if (words.isNotEmpty && words[0].isNotEmpty) {
      return words[0][0].toUpperCase();
    }
    return 'U';
  }

  Widget _buildUsernameField(FThemeData theme) {
    return FTextFormField(
      style: textFieldStyle(
        colors: theme.colors,
        style: theme.style,
        typography: theme.typography,
      ),
      controller: usernameController,
      keyboardType: TextInputType.text,
      hint: 'Enter your username',
      validator: (value) =>
          (value?.isEmpty ?? true) ? 'Please enter your username.' : null,
      label: Text(
        'Username',
        style: theme.typography.sm.copyWith(
          color: theme.colors.foreground,
          fontWeight: FontWeight.w500,
          height: 1.6,
          letterSpacing: -0.24,
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: FButton(
        onPress: () async {
          if (!formKey.currentState!.validate()) return;

          setState(() => isLoading = true);

          final newUsername = usernameController.text.trim();

          try {
            final firebaseProvider = Provider.of<FirebaseProvider>(
              context,
              listen: false,
            );

            // Simple update call - the provider handles everything
            await firebaseProvider.updateUsername(newUsername);

            showAlertDialog(
              title: 'Success',
              message: 'Username updated successfully.',
              isError: false,
            );
          } catch (e) {
            print('Error updating username: $e');
            showAlertDialog(
              title: 'Error',
              message: 'Failed to update username. Please try again.',
              isError: true,
            );
          }

          setState(() => isLoading = false);
        },
        child: const Text('Save Changes'),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.4),
        child: const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
