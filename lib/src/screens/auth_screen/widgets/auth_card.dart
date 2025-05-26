import 'package:efit/src/models/theme_model.dart';
import 'package:efit/src/screens/auth_screen/widgets/login.dart';
import 'package:efit/src/screens/auth_screen/widgets/signup.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class AuthCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeModel>(context).theme;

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
                          color: Colors.grey,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        selectedLabelTextStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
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
                            padding: const EdgeInsets.all(20),
                            child: LoginWidget(),
                          ),
                        ),
                        FTabEntry(
                          label: Text('Sign Up'),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child:
                                SignupWidget(), // Replace with Sign Up widget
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
