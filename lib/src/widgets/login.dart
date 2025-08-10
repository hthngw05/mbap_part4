import 'package:efit/routes.dart';
import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/widgets/login_facebook.dart';
import 'package:efit/src/widgets/login_google.dart';
import 'package:efit/src/widgets/login_x.dart';
import 'package:efit/theme/text_field_style.dart';
import 'package:forui/forui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// use for login include email, password, remember me checkbox and social login buttons
// handle login logic and validation
class LoginWidget extends StatefulWidget {
  @override
  State<LoginWidget> createState() => _LoginWidgetState();
}

class _LoginWidgetState extends State<LoginWidget> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool isPasswordVisible = false;
  bool isRememberMe = false;

  @override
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
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // Function to handle login
  void login() async {
    final authProvider = Provider.of<FirebaseProvider>(context, listen: false);
    await authProvider.login(
      emailController.text,
      passwordController.text,
      isRememberMe: isRememberMe,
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
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: FormField(
                  initialValue: false,
                  onSaved: (value) {
                    // Save values somewhere.
                  },

                  builder: (state) => FCheckbox(
                    label: Text(
                      'Remember me',
                      style: theme.typography.sm.copyWith(
                        fontWeight: FontWeight.w500,
                        height: 1.5,
                        letterSpacing: -0.12,
                        color: Color(0xFF6C7278),
                      ),
                    ),
                    value: isRememberMe,
                    onChange: (value) {
                      setState(() {
                        isRememberMe = value;
                      });
                    },
                  ),
                ),
              ),
              TextButton(
                onPressed: () => {
                  Navigator.of(context).pushNamed(Routes.resetPassword),
                },
                child: Text(
                  'Forgot Password?',
                  style: theme.typography.sm.copyWith(
                    color: theme.colors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FButton(
            onPress: () {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              login();
            },
            child: Text(
              'Log In',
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
