import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/widgets/auth_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/widgets/scaffold.dart';
import 'package:provider/provider.dart';

class AuthScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // call the theme provider to get the current theme
    // this is used to apply the theme to the widgets
    // so that the app can have a consistent look and feel
    final theme = Provider.of<ThemeProvider>(context).theme;

    return FScaffold(
      scaffoldStyle: FScaffoldStyle(
        systemOverlayStyle: SystemUiOverlayStyle.light,
        backgroundColor: theme.colors.muted,
        sidebarBackgroundColor: Colors.transparent,
        childPadding: EdgeInsets.zero,
        footerDecoration: BoxDecoration(),
      ),

      resizeToAvoidBottomInset: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            reverse: true,
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: ConstrainedBox(
              // this ensures that the content takes at least the full height of the screen
              // allow the page to scroll when keyboard is open
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // this is the header of the auth screen
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 40),
                          Image.asset(
                            'assets/images/logo.png',
                            width: 100,
                            height: 100,
                          ),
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
                    AuthCard(), // login and signup card
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
