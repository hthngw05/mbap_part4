import 'package:efit/src/models/theme_model.dart';
import 'package:efit/src/screens/auth_screen/widgets/auth_card.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:forui/widgets/scaffold.dart';
import 'package:provider/provider.dart';

class AuthScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeModel>(context).theme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Image.asset('assets/images/logo.png', width: 100, height: 100),
              const SizedBox(height: 20),
              Text(
                'Get Started Now',
                style: theme.typography.xl5.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  letterSpacing: -0.64,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Create an account or log in to explore about our app',
                style: theme.typography.sm.copyWith(
                  height: 1.4,
                  letterSpacing: -0.13,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        AuthCard(),
      ],
    );
  }
}
//  FScaffold(
//       style: FScaffoldStyle(
//         backgroundColor: theme.colors.muted,
//         childPadding: EdgeInsets.zero,
//         footerDecoration: BoxDecoration(color: theme.colors.muted),
//       ),
      