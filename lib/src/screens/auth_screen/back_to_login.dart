import 'package:efit/routes.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class BackToLogin extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    // get the email value passed from reset password page
    // this is used to show the email in the message
    final String email =
        ModalRoute.of(context)!.settings.arguments as String? ?? '';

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
                  Navigator.pop(context); //  go back to the previous screen
                },
              ),
            ],
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 30.0),
        child: Column(
          children: [
            SizedBox(height: 60.0),
            Image(
              image: AssetImage('assets/images/reset_pw_icon.png'),
              width: 100.0,
              height: 100.0,
            ),
            SizedBox(height: 50.0),
            Text.rich(
              TextSpan(
                text: 'We have sent a link to ',
                style: theme.typography.base.copyWith(
                  color: theme.colors.foreground,
                  height: 1.6,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.32,
                ),
                children: [
                  TextSpan(
                    text: email,
                    style: theme.typography.base.copyWith(
                      color: Color(0xFF348E2B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(text: ' with instructions to reset your password.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 30.0),
            FButton(
              style: FButtonStyle.primary(),
              onPress: () => {
                Navigator.of(context).pushReplacementNamed(Routes.auth),
              },
              child: Text(
                'Back to Login',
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
    );
  }
}
