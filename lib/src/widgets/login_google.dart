import 'package:efit/src/providers/firebase_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:efit/theme/google_logo.dart';
import 'package:efit/src/providers/theme_provider.dart';

// This widget represents the Google login button
// It uses the AuthManager to handle the login process
class LoginGoogle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        shape: CircleBorder(
          side: BorderSide(color: theme.colors.border, width: 1),
        ),
        padding: EdgeInsets.all(0),
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
      ),
      onPressed: () {
        context.read<FirebaseProvider>().signInWithGoogle();
      },
      child: ClipOval(
        child: Container(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: GoogleLogo(size: 25),
          ),
        ),
      ),
    );
  }
}
