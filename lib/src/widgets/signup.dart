import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/widgets/login_facebook.dart';
import 'package:efit/src/widgets/login_google.dart';
import 'package:efit/src/widgets/login_x.dart';
import 'package:efit/theme/text_field_style.dart';
import 'package:forui/forui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// use for signup include email, username, password and social login buttons
// handle signup logic and validation
class SignupWidget extends StatefulWidget {
  @override
  State<SignupWidget> createState() => _SignupWidgetState();
}

class _SignupWidgetState extends State<SignupWidget> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool isPasswordVisible = false;

  void initState() {
    super.initState();
    emailController.addListener(clearFirebaseError);
    passwordController.addListener(clearFirebaseError);
  }

  void clearFirebaseError() {
    final auth = Provider.of<FirebaseProvider>(context, listen: false);
    if (auth.errorMessage != null) {
      auth.clearError(); //
    }
  }

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // Function to handle signup
  void signup() async {
    final authProvider = Provider.of<FirebaseProvider>(context, listen: false);
    await authProvider.signup(
      emailController.text,
      passwordController.text,
      usernameController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;
    return Form(
      key: formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FTextFormField.email(
            style: textFieldStyle(
              colors: theme.colors,
              style: theme.style,
              typography: theme.typography,
            ),
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofocus: true,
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
          FTextFormField(
            style: textFieldStyle(
              colors: theme.colors,
              style: theme.style,
              typography: theme.typography,
            ),
            controller: usernameController,
            keyboardType: TextInputType.text,
            hint: 'Enter your username',
            label: Text(
              'Username',
              style: theme.typography.sm.copyWith(
                color: theme.colors.foreground,
                fontWeight: FontWeight.w500,
                height: 1.6,
                letterSpacing: -0.24,
              ),
            ),
            validator: (value) => (value?.isNotEmpty ?? false)
                ? null
                : 'Please enter a valid username.',
          ),
          const SizedBox(height: 16),
          FTextFormField.password(
            style: textFieldStyle(
              colors: theme.colors,
              style: theme.style,
              typography: theme.typography,
            ),
            controller: passwordController,
            keyboardType: TextInputType.visiblePassword,
            hint: 'Enter your password',
            obscureText: !isPasswordVisible,
            suffixBuilder: (context, value, child) {
              context.read<ThemeProvider>().theme;
              return IconButton(
                icon: Icon(
                  isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                  color: Color(0xFF6C7278),
                ),
                onPressed: () {
                  setState(() {
                    isPasswordVisible = !isPasswordVisible;
                  });
                },
              );
            },
            label: Text(
              'Password',
              style: theme.typography.sm.copyWith(
                color: theme.colors.foreground,
                fontWeight: FontWeight.w500,
                height: 1.6,
                letterSpacing: -0.24,
              ),
            ),
            validator: (value) => 8 <= (value?.length ?? 0)
                ? null
                : 'Password must be at least 8 characters long.',
          ),
          const SizedBox(height: 8),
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
            onPress: () {
              if (!formKey.currentState!.validate()) {
                return;
              }
              formKey.currentState!.save();
              signup();
            },
            child: Text(
              'Sign Up',
              style: theme.typography.base.copyWith(
                fontWeight: FontWeight.w500,
                height: 1.4,
                letterSpacing: -0.14,
                color: theme.colors.primaryForeground,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: Divider(color: theme.colors.border)),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'Or',
                  style: TextStyle(
                    color: Colors.black.withAlpha(210),
                    fontSize: theme.typography.sm.fontSize,
                  ),
                ),
              ),
              Expanded(child: Divider(color: theme.colors.border)),
            ],
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [LoginGoogle(), LoginFacebook(), LoginX()],
          ),
        ],
      ),
    );
  }
}
