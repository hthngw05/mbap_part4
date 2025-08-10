import 'package:efit/firebase_options.dart';
import 'package:efit/providers.dart';
import 'package:efit/routes.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/screens/auth_screen/auth_layout.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show BindingBase, kIsWeb;
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';

Future<void> main() async {
  BindingBase.debugZoneErrorsAreFatal =
      true; // Ensure that errors in the binding zone are fatal in debug mode

  // firebase initialization is required before using any Firebase services
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (Firebase.apps.isEmpty) {
      throw Exception('Firebase initialization failed - no apps created');
    }
  } catch (e) {
    runApp(FirebaseErrorApp(error: e.toString()));
    return;
  }

  // facebook authentication set up for web
  if (kIsWeb) {
    try {
      await FacebookAuth.instance.webAndDesktopInitialize(
        appId: '2810041456052092',
        cookie: true,
        xfbml: true,
        version: 'v15.0',
      );
    } catch (e) {
      print('Facebook Auth failed: $e');
      // Continue even if Facebook auth fails
    }
  }
  runApp(MyApp());
}

// Error screen for Firebase initialization failures
class FirebaseErrorApp extends StatelessWidget {
  final String error;
  const FirebaseErrorApp({Key? key, required this.error}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 60, color: Colors.red),
                const SizedBox(height: 20),
                const Text(
                  'Firebase Initialization Error',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Please check your connection and try again',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Use centralized provider system
    return MultiProvider(
      providers: Providers.getProviders(), // All providers managed centrally
      child: _AppContent(),
    );
  }
}

// App content that consumes both Firebase and Theme providers
class _AppContent extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer2<ThemeProvider, FirebaseProvider>(
      builder: (context, themeProvider, firebaseProvider, child) {
        final theme = themeProvider.theme;

        // wrap the MaterialApp with FTheme to apply custom ForUi theme consistently
        return MaterialApp(
          // localizations for ForUI
          localizationsDelegates: FLocalizations.localizationsDelegates,
          supportedLocales: FLocalizations.supportedLocales,

          // custom forui theme applied across the widget tree
          builder: (_, child) => child == null
              ? const Center(child: CircularProgressIndicator())
              : FTheme(data: theme, child: child),

          // fallback to material theme for widgets that dont support ForUI
          theme: theme.toApproximateMaterialTheme(),

          // register route definitions for screen navigation
          routes: Routes.routes,

          // entry point of the app for auth handling and redirection
          home: const AuthLayout(),

          // disable debug banner in the top right corner
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
