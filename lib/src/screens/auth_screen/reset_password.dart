import 'package:efit/routes.dart';
import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/theme/text_field_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class ResetPassword extends StatefulWidget {
  @override
  State<ResetPassword> createState() => _ResetPasswordState();
}

class _ResetPasswordState extends State<ResetPassword> {
  // Controllers for the form fields
  final TextEditingController emailController = TextEditingController();
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  // Function to handle password reset
  // It validates the email and calls the reset password method from AuthManager
  void resetPassword() async {
    // if input not valid, dont continue
    if (!formKey.currentState!.validate()) return;

    final auth = Provider.of<FirebaseProvider>(context, listen: false);
    await auth.resetPassword(emailController.text.trim());

    if (auth.errorMessage == null) {
      // if no error, navigate to back to login screen with the email
      // pushReplacementNamed is used to replace the current screen with the new one
      // it is better than push because it removes the current screen from the stack
      Navigator.pushReplacementNamed(
        context,
        Routes.backToLogin,
        arguments: emailController.text.trim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return FScaffold(
      childPad: false,
      resizeToAvoidBottomInset: false,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FHeader.nested(
            title: Text(
              'Reset Password',
              style: theme.typography.xl.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.4,
                color: theme.colors.foreground,
              ),
            ),
            prefixes: [
              FHeaderAction.back(
                onPress: () {
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 30.0),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 20.0),
              SizedBox(
                width: 200.0,
                child: Text(
                  'We will email you\na link to reset your password.',
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: theme.typography.base.copyWith(
                    color: theme.colors.foreground,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.32,
                  ),
                ),
              ),
              SizedBox(height: 30.0),
              FTextFormField.email(
                style: textFieldStyle(
                  colors: theme.colors,
                  style: theme.style,
                  typography: theme.typography,
                ),
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                hint: 'Enter your email',
                label: Text(
                  'Email',
                  style: theme.typography.sm.copyWith(
                    color: theme.colors.foreground,
                    fontWeight: FontWeight.w500,
                    height: 1.6,
                    letterSpacing: -0.24,
                  ),
                ),
                validator: (value) => (value?.contains('@') ?? false)
                    ? null
                    : 'Please enter a valid email.',
              ),
              const SizedBox(height: 16),
              Consumer<FirebaseProvider>(
                builder: (context, authProvider, child) {
                  final error = authProvider.errorMessage;
                  if (error == null || error.isEmpty)
                    return SizedBox.shrink(); // hides the widget
                  return Text(
                    error,
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: theme.typography.sm.fontSize,
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              FButton(
                style: FButtonStyle.primary(),
                onPress: () => {resetPassword()},
                child: Text(
                  'Send',
                  style: theme.typography.base.copyWith(
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                    letterSpacing: -0.14,
                    color: theme.colors.primaryForeground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
