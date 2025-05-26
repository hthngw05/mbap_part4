import 'package:efit/src/models/theme_model.dart' show ThemeModel;
import 'package:efit/src/widgets/login_google.dart';
import 'package:forui/forui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class LoginWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeModel>(context).theme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FTextFormField.email(hint: 'cyberking123@gmail.com'),
        const SizedBox(height: 16),
        FTextFormField.password(hint: '*******'),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FCheckbox(
                label: Text(
                  'Remember me',
                  style: theme.typography.xs.copyWith(
                    fontWeight: FontWeight.w500,
                    height: 1.5,
                    letterSpacing: -0.12,
                    color: Color(0xFF6C7278),
                  ),
                ),
                value: false,
                onChange: (value) {},
              ),
            ),
            TextButton(
              onPressed: () {},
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
        const SizedBox(height: 24),
        FButton(
          style: FButtonStyle.primary,
          onPress: () {},
          child: Text(
            'Log In',
            style: theme.typography.sm.copyWith(
              fontWeight: FontWeight.w500,
              height: 1.4,
              letterSpacing: -0.14,
              color: theme.colors.primaryForeground,
            ),
          ),
        ),
        const SizedBox(height: 24),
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
        const SizedBox(height: 24),
        LoginGoogle(),
      ],
    );
  }
}
