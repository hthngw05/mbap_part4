import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twitter_login/twitter_login.dart';

class FirebaseService {
  final FirebaseAuth firebaseAuth =
      FirebaseAuth.instance; // allow to use firebase auth
  // get current user if user is logged in
  User? get currentUser => firebaseAuth.currentUser; // get current user

  // listen if user sign in or sign out
  // this will return a stream of User? which will be null if user is not logged in
  // is useful to listen to auth state changes
  Stream<User?> get authStateChanges =>
      firebaseAuth.authStateChanges(); // stream to listen to auth state changes

  // register a new user with email and password
  Future<UserCredential> signUpUser({
    required String email,
    required String password,
    required String username,
  }) async {
    final credential = await firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await credential.user?.updateDisplayName(username);
    return credential;
  }

  // for login user
  Future<UserCredential> loginUser({
    required String email,
    required String password,
  }) {
    return firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // logout just clear the user session using FirebaseAuth
  Future<void> signOutUser() async {
    await firebaseAuth.signOut();
  }

  // when user forget password send email to rest
  Future<void> resetPassword({required String email}) async {
    await firebaseAuth.sendPasswordResetEmail(email: email);
  }

  // for change password
  // need old password to reauthenticate the user
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final user = firebaseAuth.currentUser!;
    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: oldPassword,
    );
    await user.reauthenticateWithCredential(credential); // double confirm user
    await user.updatePassword(newPassword);
  }

  // google sign in
  Future<dynamic> signInWithGoogle() async {
    try {
      // google configuration
      GoogleSignInAccount? googleUser = await GoogleSignIn(
        clientId:
            '110767598171-9t7s4gipa9u8nkortnn9ao4028ac0ds6.apps.googleusercontent.com',
      ).signIn();
      GoogleSignInAuthentication? googleAuth = await googleUser?.authentication;
      OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth?.accessToken,
        idToken: googleAuth?.idToken,
      );
      return await FirebaseAuth.instance.signInWithCredential(credential);
    } catch (e) {
      print('Google Sign-In failed: $e');
      return null;
    }
  }

  // google log out also need to call google sign out
  Future<void> signOutGoogle() async {
    await GoogleSignIn().signOut();
    await FirebaseAuth.instance.signOut();
  }

  // sign out facebook
  Future<void> signOutFacebook() async {
    await FacebookAuth.instance.logOut();
    await FirebaseAuth.instance.signOut();
  }

  // twitter sign out
  Future<void> signOutTwitter() async {
    await FirebaseAuth.instance.signOut();
  }

  // facebook sign in
  Future<UserCredential?> signInWithFacebook() async {
    final LoginResult loginResult = await FacebookAuth.instance.login();

    switch (loginResult.status) {
      case LoginStatus.success:
        final accessToken = loginResult.accessToken!;
        final OAuthCredential credential = FacebookAuthProvider.credential(
          accessToken.tokenString,
        );

        return await FirebaseAuth.instance.signInWithCredential(credential);

      case LoginStatus.cancelled:
        print('Facebook login was cancelled by the user.');
        return null;

      case LoginStatus.failed:
        print('Facebook login failed: ${loginResult.message}');
        throw FirebaseAuthException(
          code: 'ERROR_FACEBOOK_LOGIN_FAILED',
          message: loginResult.message,
        );

      default:
        throw FirebaseAuthException(
          code: 'ERROR_UNKNOWN',
          message: 'Unknown Facebook login error.',
        );
    }
  }

  // delete user account email and password and facebook/google
  Future<void> deleteUserAccount() async {
    final user = firebaseAuth.currentUser;
    if (user == null)
      throw FirebaseAuthException(
        code: 'NO_USER',
        message: 'No user is logged in.',
      );

    try {
      await user.delete(); // Try direct delete
    } on FirebaseAuthException catch (e) {
      if (e.code == "requires-recent-login") {
        await _reauthenticateAndDelete(user);
      } else {
        rethrow;
      }
    }
  }

  Future<void> _reauthenticateAndDelete(User user) async {
    try {
      final providerData = user.providerData;
      if (providerData.isEmpty)
        throw FirebaseAuthException(
          code: 'NO_PROVIDER',
          message: 'No auth provider found.',
        );

      final providerId = providerData.first.providerId;

      if (providerId == TwitterAuthProvider().providerId) {
        final twitterLogin = TwitterLogin(
          apiKey: 'l7PDlYnCszIK9xHxK0rgGzLMB',
          apiSecretKey: 'JP8RMPR6Xmh4ATlcy1VUcAMIxy5EZFldIHKFMZhCvnazIMFUl5',
          redirectURI: 'https://efit-61a40.firebaseapp.com/__/auth/handler',
        );
        final authResult = await twitterLogin.login();
        if (authResult.status != TwitterLoginStatus.loggedIn ||
            authResult.authToken == null ||
            authResult.authTokenSecret == null) {
          throw FirebaseAuthException(
            code: 'TWITTER_AUTH_FAILED',
            message: 'Twitter reauthentication failed.',
          );
        }
        final credential = TwitterAuthProvider.credential(
          accessToken: authResult.authToken!,
          secret: authResult.authTokenSecret!,
        );
        await user.reauthenticateWithCredential(credential);
      } else if (providerId == GoogleAuthProvider().providerId) {
        final googleUser = await GoogleSignIn().signInSilently();
        final googleAuth = await googleUser?.authentication;
        if (googleAuth == null)
          throw FirebaseAuthException(
            code: 'GOOGLE_AUTH_FAILED',
            message: 'Google auth failed',
          );
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        await user.reauthenticateWithCredential(credential);
      } else if (providerId == FacebookAuthProvider().providerId) {
        final result = await FacebookAuth.instance.expressLogin();
        if (result.status != LoginStatus.success ||
            result.accessToken == null) {
          throw FirebaseAuthException(
            code: 'FACEBOOK_AUTH_FAILED',
            message: 'Facebook reauthentication failed.',
          );
        }
        final credential = FacebookAuthProvider.credential(
          result.accessToken!.tokenString,
        );
        await user.reauthenticateWithCredential(credential);
      } else if (providerId == EmailAuthProvider.PROVIDER_ID) {
        final prefs = await SharedPreferences.getInstance();
        final email = prefs.getString('email');
        final password = prefs.getString('password');
        if (email == null || password == null) {
          throw FirebaseAuthException(
            code: 'NO_EMAIL_CREDENTIALS',
            message: 'Email credentials not found for reauthentication.',
          );
        }
        final credential = EmailAuthProvider.credential(
          email: email,
          password: password,
        );
        await user.reauthenticateWithCredential(credential);
      }

      await user.delete();
    } catch (e) {
      rethrow;
    }
  }

  // twitter sign in
  Future<UserCredential?> signInWithTwitter() async {
    try {
      TwitterLogin twitterLogin = TwitterLogin(
        apiKey:
            'l7PDlYnCszIK9xHxK0rgGzLMB', // Replace with your Twitter API key
        apiSecretKey:
            'JP8RMPR6Xmh4ATlcy1VUcAMIxy5EZFldIHKFMZhCvnazIMFUl5', // Replace with your secret
        redirectURI:
            'https://efit-61a40.firebaseapp.com/__/auth/handler', // eg. https://your-app.firebaseapp.com/__/auth/handler
      );

      if (kIsWeb) {
        return await FirebaseAuth.instance.signInWithPopup(
          TwitterAuthProvider(),
        );
      }

      final authResult = await twitterLogin.login();

      switch (authResult.status) {
        case TwitterLoginStatus.loggedIn:
          final twitterAuthCredential = TwitterAuthProvider.credential(
            accessToken: authResult.authToken!,
            secret: authResult.authTokenSecret!,
          );
          return await FirebaseAuth.instance.signInWithCredential(
            twitterAuthCredential,
          );

        case TwitterLoginStatus.cancelledByUser:
          print('Twitter login cancelled by user.');
          return null;

        case TwitterLoginStatus.error:
          print('Twitter login error: ${authResult.errorMessage}');
          throw FirebaseAuthException(
            code: 'ERROR_TWITTER_LOGIN_FAILED',
            message: authResult.errorMessage,
          );

        default:
          throw FirebaseAuthException(
            code: 'ERROR_UNKNOWN',
            message: 'Unknown Twitter login error.',
          );
      }
    } catch (e) {
      print('Twitter sign-in failed: $e');
      rethrow;
    }
  }

  // update username
  Future<void> updateUsername(String newUsername) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // update the username in firebase
      await user.updateDisplayName(newUsername);
      await user.reload();
    } else {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No user is currently signed in.',
      );
    }
  }

  //
}
