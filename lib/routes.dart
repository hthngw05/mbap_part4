import 'package:efit/src/models/clothing_item.dart';
import 'package:efit/src/models/subscription_tier.dart';
import 'package:efit/src/screens/add_item.dart';
import 'package:efit/src/screens/auth_screen/auth_screen.dart';
import 'package:efit/src/screens/auth_screen/back_to_login.dart';
import 'package:efit/src/screens/change_password.dart';
import 'package:efit/src/screens/closet_screen.dart';
import 'package:efit/src/screens/edit_item.dart';
import 'package:efit/src/screens/edit_profile.dart';
import 'package:efit/src/screens/outfit_generation.dart';
import 'package:efit/src/screens/outfit_screen.dart';
import 'package:efit/src/screens/payment_screen.dart';
import 'package:efit/src/screens/premium_screen.dart';
import 'package:efit/src/screens/payment_success_screen.dart';
import 'package:efit/src/screens/payment_failure_screen.dart';
import 'package:efit/src/screens/auth_screen/auth_layout.dart';
import 'package:efit/src/widgets/nav_scaffold.dart';
import 'package:efit/src/screens/auth_screen/reset_password.dart';
import 'package:efit/src/screens/settings.dart';
import 'package:flutter/material.dart';

// a centralized class to manage all routes in the app
// we put all the routes here so everything is in one place making it easier to manage
class Routes {
  Routes._(); // prevent someone from instantiating this class

  // name for screens so we dont have to use strings everywhere
  static const String homeScreen = '/home-screen';
  static const String auth = '/auth';
  static const String resetPassword = '/reset-password';
  static const String backToLogin = '/back-to-login';
  static const String uploadPhoto = '/upload-photo';
  static const String addItem = '/add-item';
  static const String closetScreen = '/closet-screen';
  static const String editItem = '/edit-item';
  static const String settingsScreen = '/settings-screen';
  static const String changePassword = '/change-password';
  static const String outfitScreen = '/outfit-screen';
  static const String outfitGeneration = '/outfit-generation';
  static const String premiumScreen = '/premium-screen';
  static const String paymentScreen = '/payment-screen';
  static const String paymentSuccess = '/payment-success';
  static const String paymentFailure = '/payment-failure';
  static const String authLayout = '/auth-layout';
  static const String editProfile = '/edit-profile';

  // actual map for routing used by MaterialApp
  // for example, to navigate to the home screen, use Navigator.of(context).pushNamed(Routes.homeScreen);
  // instead of using strings directly like Navigator.of(context).pushNamed('/home-screen'); which is error-prone
  static final Map<String, WidgetBuilder> routes = <String, WidgetBuilder>{
    auth: (BuildContext context) => AuthScreen(),
    resetPassword: (BuildContext context) => ResetPassword(),
    backToLogin: (BuildContext context) => BackToLogin(),
    homeScreen: (BuildContext context) => NavScaffold(),
    addItem: (BuildContext context) {
      // Get arguments passed from navigation
      final Map<String, dynamic>? args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

      // Pass the image path to AddItem if it exists
      final String? imagePath = args?['imagePath'];
      return AddItem(imagePath: imagePath);
    },
    closetScreen: (BuildContext context) => ClosetScreen(),
    editItem: (BuildContext context) {
      final ClothingItem? item =
          ModalRoute.of(context)?.settings.arguments as ClothingItem?;
      if (item != null) {
        return EditItem(item: item);
      } else {
        // If no item provided, navigate back
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.of(context).pop();
        });
        return const Scaffold(body: Center(child: Text('No item to edit')));
      }
    },
    settingsScreen: (BuildContext context) => SettingsScreen(),
    changePassword: (BuildContext context) => ChangePassword(),
    outfitScreen: (BuildContext context) => OutfitScreen(),
    outfitGeneration: (BuildContext context) => OutfitGenerationScreen(),
    premiumScreen: (BuildContext context) => PremiumScreen(),
    paymentScreen: (BuildContext context) {
      final Map<String, dynamic>? args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

      final SubscriptionTier tier = args?['tier'] ?? SubscriptionTier.monthly;
      final VoidCallback onPaymentSuccess = args?['onPaymentSuccess'] ?? () {};

      return PaymentScreen(tier: tier, onPaymentSuccess: onPaymentSuccess);
    },
    paymentSuccess: (BuildContext context) {
      final Map<String, dynamic>? args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

      final SubscriptionTier tier = args?['tier'] ?? SubscriptionTier.monthly;
      final double amount = args?['amount'] ?? 2.99;
      final VoidCallback onContinue = args?['onContinue'] ?? () {};

      return PaymentSuccessScreen(
        tier: tier,
        amount: amount,
        onContinue: onContinue,
      );
    },
    paymentFailure: (BuildContext context) {
      final Map<String, dynamic>? args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

      final SubscriptionTier tier = args?['tier'] ?? SubscriptionTier.monthly;
      final double amount = args?['amount'] ?? 2.99;
      final String? errorCode = args?['errorCode'];
      final bool isTimeout = args?['isTimeout'] ?? false;
      final VoidCallback onRetry = args?['onRetry'] ?? () {};
      final VoidCallback onCancel = args?['onCancel'] ?? () {};

      return PaymentFailureScreen(
        tier: tier,
        amount: amount,
        errorCode: errorCode,
        isTimeout: isTimeout,
        onRetry: onRetry,
        onCancel: onCancel,
      );
    },
    authLayout: (BuildContext context) => AuthLayout(),
    editProfile: (BuildContext context) => EditProfile(),
  };
}
