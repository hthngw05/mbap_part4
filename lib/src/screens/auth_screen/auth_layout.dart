import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/screens/auth_screen/auth_screen.dart';
import 'package:efit/src/widgets/loading_overlay.dart';
import 'package:efit/src/widgets/nav_scaffold.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// this page check if the user is already logged in or not
// if the user is logged in, it will show the home screen else it will show the auth screen
class AuthLayout extends StatefulWidget {
  const AuthLayout({super.key, this.pageIfNotConnected});

  final Widget? pageIfNotConnected;

  @override
  State<AuthLayout> createState() => _AuthLayoutState();
}

class _AuthLayoutState extends State<AuthLayout> {
  // function to sign out user if remember_me is not checked

  @override
  void initState() {
    super.initState();
    signOutIfNotRemembered();
  }

  void signOutIfNotRemembered() async {
    // get the remember_me preference from shared preferences
    final prefs = await SharedPreferences.getInstance();
    final isRememberMe = prefs.getBool('remember_me') ?? false;
    final user = FirebaseAuth.instance.currentUser;

    // log user out if they are log in and did not check remember_me
    if (!isRememberMe && user != null) {
      await FirebaseAuth.instance.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FirebaseProvider>(
      builder: (context, authManager, _) {
        // listen to the auth state changes
        return StreamBuilder<User?>(
          stream: authManager.authStateChanges,
          builder: (context, snapshot) {
            // if the snapshot is still loading, show the loading overlay
            if (snapshot.connectionState == ConnectionState.waiting) {
              return LoadingOverlay();
            }
            // if the user already login, go to home screen
            if (snapshot.hasData) {
              return NavScaffold(); // Logged in
            }

            // if not login, go to the auth screen
            // this is where the user will see the login and signup options
            return widget.pageIfNotConnected ?? AuthScreen(); // Not logged in
          },
        );
      },
    );
  }
}
