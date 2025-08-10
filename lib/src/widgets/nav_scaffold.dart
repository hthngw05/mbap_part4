import 'package:efit/src/providers/navigation_provider.dart';
import 'package:efit/src/screens/closet_screen.dart';
import 'package:efit/src/screens/home_screen.dart';
import 'package:efit/src/screens/outfit_generation.dart';
import 'package:efit/src/screens/outfit_screen.dart';
import 'package:efit/src/screens/premium_screen.dart';
import 'package:efit/src/widgets/bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

// This is the main navigation scaffold for the app
// It uses a BottomNavigationBar to switch between different screens
// it call the nav provider to get the current index and display the corresponding page
class NavScaffold extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeScreen(),
      ClosetScreen(),
      OutfitGenerationScreen(),
      OutfitScreen(),
      PremiumScreen(),
    ];

    return Consumer<NavigationProvider>(
      builder: (context, navigationProvider, child) {
        final theme = FTheme.of(context);
        final index = navigationProvider.currentIndex; // Get the current index
        return FScaffold(
          scaffoldStyle: FScaffoldStyle(
            systemOverlayStyle: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            ),
            backgroundColor: Colors.white,
            sidebarBackgroundColor: Colors.white,
            childPadding: EdgeInsets.zero,
            footerDecoration: BoxDecoration(color: theme.colors.muted),
          ),
          resizeToAvoidBottomInset: true,
          footer: BottomNav(),
          child: pages[index], // Show the page based on the index
        );
      },
    );
  }
}
