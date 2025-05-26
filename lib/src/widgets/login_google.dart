import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'package:efit/theme/google_logo.dart';
import 'package:efit/src/models/theme_model.dart' show ThemeModel;

class LoginGoogle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeModel>(context).theme;

    return FButton(
      style: FButtonStyle.outline,
      onPress: () {},
      prefix: GoogleLogo(size: 20),
      child: Text(
        'Continue with Google',
        style: theme.typography.sm.copyWith(
          fontWeight: FontWeight.w500,
          height: 1.4,
          letterSpacing: -0.14,
          color: theme.colors.foreground,
        ),
      ),
    );
  }
}
