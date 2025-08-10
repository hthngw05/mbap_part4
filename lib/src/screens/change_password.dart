import 'package:efit/src/constants/app_constant.dart';
import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/widgets/alert.dart';
import 'package:efit/theme/text_field_style.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class ChangePassword extends StatefulWidget {
  @override
  State<ChangePassword> createState() => _ChangePasswordState();
}

class _ChangePasswordState extends State<ChangePassword> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController oldPasswordController = TextEditingController();
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool isLoading = false;
  bool showAlert = false;

  // Alert variables
  String alertTitle = '';
  String alertMessage = '';
  Color alertColor = Colors.green.shade100;
  Color borderColor = Colors.green;
  Color textColor = Colors.black;
  IconData alertIcon = FIcons.check;

  // Password visibility
  bool oldPasswordVisible = false;
  bool newPasswordVisible = false;
  bool confirmPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    oldPasswordController.addListener(clearFirebaseError);
    newPasswordController.addListener(clearFirebaseError);
    confirmPasswordController.addListener(clearFirebaseError);
  }

  void clearFirebaseError() {
    final authProvider = Provider.of<FirebaseProvider>(context, listen: false);
    if (authProvider.errorMessage != null) {
      authProvider.clearError();
    }
  }

  @override
  void dispose() {
    oldPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void showSaveAlert({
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
    Future.delayed(AppConstants.longAnimation * 6, () {
      if (!mounted) return;
      setState(() {
        showAlert = false;
      });
    });
  }

  Future<void> changePassword() async {
    FocusScope.of(context).unfocus();
    final authProvider = Provider.of<FirebaseProvider>(context, listen: false);
    final currentForm = formKey.currentState;

    if (currentForm != null && currentForm.validate()) {
      final oldPassword = oldPasswordController.text.trim();
      final newPassword = newPasswordController.text.trim();
      final confirmPassword = confirmPasswordController.text.trim();

      if (newPassword != confirmPassword) {
        showSaveAlert(
          title: 'Error',
          message: 'New password and confirm password do not match.',
          isError: true,
        );
        return;
      }

      setState(() => isLoading = true);

      await authProvider.changePassword(oldPassword, newPassword);

      setState(() => isLoading = false);

      if (authProvider.errorMessage != null) {
        showSaveAlert(
          title: 'Error',
          message: authProvider.errorMessage!,
          isError: true,
        );
      } else {
        showSaveAlert(
          title: 'Success',
          message: 'Password changed successfully.',
          isError: false,
        );
        oldPasswordController.clear();
        newPasswordController.clear();
        confirmPasswordController.clear();
      }
    } else {
      showSaveAlert(
        title: 'Error',
        message: 'Please fill in all fields correctly.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return FScaffold(
      childPad: false,
      resizeToAvoidBottomInset: false,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    _buildPasswordField(
                      theme: theme,
                      controller: oldPasswordController,
                      label: 'Current Password',
                      hint: 'Enter your current password',
                      isVisible: oldPasswordVisible,
                      onToggleVisibility: () => setState(() {
                        oldPasswordVisible = !oldPasswordVisible;
                      }),
                      validator: (value) => (value?.isEmpty ?? true)
                          ? 'Please enter your current password.'
                          : null,
                    ),
                    const SizedBox(height: AppConstants.defaultPadding),
                    _buildPasswordField(
                      theme: theme,
                      controller: newPasswordController,
                      label: 'New Password',
                      hint: 'Enter your new password',
                      isVisible: newPasswordVisible,
                      onToggleVisibility: () => setState(() {
                        newPasswordVisible = !newPasswordVisible;
                      }),
                      validator: (value) => (value?.isEmpty ?? true)
                          ? 'Please enter your new password.'
                          : null,
                    ),
                    const SizedBox(height: AppConstants.defaultPadding),
                    _buildPasswordField(
                      theme: theme,
                      controller: confirmPasswordController,
                      label: 'Confirm New Password',
                      hint: 'Re-enter your new password',
                      isVisible: confirmPasswordVisible,
                      onToggleVisibility: () => setState(() {
                        confirmPasswordVisible = !confirmPasswordVisible;
                      }),
                      validator: (value) => (value?.isEmpty ?? true)
                          ? 'Please re-enter your new password.'
                          : null,
                    ),
                    const SizedBox(height: AppConstants.defaultPadding * 1.6),
                    _buildSaveButton(),
                  ],
                ),
              ),
            ),
            if (isLoading) _buildLoadingOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(FThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 10.0),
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
              'Change Password',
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

  Widget _buildPasswordField({
    required FThemeData theme,
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool isVisible,
    required VoidCallback onToggleVisibility,
    String? Function(String?)? validator,
  }) {
    return FTextFormField.password(
      style: textFieldStyle(
        colors: theme.colors,
        style: theme.style,
        typography: theme.typography,
      ),
      validator: validator,
      controller: controller,
      keyboardType: TextInputType.visiblePassword,
      hint: hint,
      obscureText: !isVisible,
      suffixBuilder: (context, value, child) {
        return IconButton(
          icon: Icon(
            isVisible ? Icons.visibility : Icons.visibility_off,
            color: theme.colors.mutedForeground,
          ),
          onPressed: onToggleVisibility,
        );
      },
      label: Text(
        label,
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
        onPress: changePassword,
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
