import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/widgets/login.dart';
import 'package:efit/src/widgets/signup.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

// this is the card that wrap around the login and signup widgets
// give a nice box look for form
class AuthCard extends StatefulWidget {
  @override
  State<AuthCard> createState() => _AuthCardState();
}

class _AuthCardState extends State<AuthCard> {
  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;
    return Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: FCard(
              style: FCardStyle(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  color: theme.colors.background,
                ),
                contentStyle: FCardContentStyle(
                  titleTextStyle: TextStyle(),
                  subtitleTextStyle: TextStyle(),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    FTabs(
                      style: FTabsStyle(
                        unselectedLabelTextStyle: theme.typography.sm.copyWith(
                          color: theme.colors.foreground,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colors.foreground.withAlpha(10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        selectedLabelTextStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: theme.colors.foreground,
                        ),
                        indicatorDecoration: BoxDecoration(
                          color: theme.colors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedOutlineStyle: FFocusedOutlineStyle(
                          color: theme.colors.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      children: [
                        FTabEntry(
                          label: Text('Log In'),
                          child: Padding(
                            padding: const EdgeInsets.all(10.0),
                            child: LoginWidget(),
                          ),
                        ),
                        FTabEntry(
                          label: Text('Sign Up'),
                          child: Padding(
                            padding: const EdgeInsets.all(10.0),
                            child: SignupWidget(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
