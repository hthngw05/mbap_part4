import 'package:efit/routes.dart';
import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/providers/navigation_provider.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// this page let user change password, choose their theme, delete account and log out
class SettingsScreen extends StatefulWidget {
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  void showLogoutDialog(BuildContext context) {
    final theme = FTheme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.logout, color: theme.colors.destructive, size: 24),
            const SizedBox(width: 8),
            const Text('Log Out'),
          ],
        ),
        content: const Text(
          'Are you sure you want to log out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: theme.colors.mutedForeground),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              logout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colors.destructive,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }

  void showDeleteAccountDialog(BuildContext context) {
    final theme = FTheme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              (FIcons.userRoundX),
              color: theme.colors.destructive,
              size: 24,
            ),
            const SizedBox(width: 8),
            const Text('Delete Account'),
          ],
        ),
        content: const Text(
          'Are you sure you want to delete your account? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: theme.colors.mutedForeground),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              deleteAccount();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colors.destructive,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );
  }

  void showCancelSubscriptionDialog(
    BuildContext context,
    FirebaseProvider firebaseProvider,
  ) {
    final theme = FTheme.of(context);
    final userModel = firebaseProvider.userModel;
    final planName = userModel?.accountTier.displayName ?? 'Premium';
    final expiryDate = userModel?.premiumExpiresAt;
    final daysRemaining = expiryDate != null
        ? expiryDate.difference(DateTime.now()).inDays
        : 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              Icons.cancel_outlined,
              color: theme.colors.destructive,
              size: 24,
            ),
            const SizedBox(width: 8),
            const Text('Cancel Subscription'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to cancel your $planName subscription?',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colors.muted.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What happens:',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: theme.colors.foreground,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildBulletPoint(
                    theme,
                    'Your premium features will be removed',
                  ),
                  _buildBulletPoint(theme, 'You\'ll return to the free plan'),
                  _buildBulletPoint(
                    theme,
                    'Daily outfit generation will be limited to 3',
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Keep Premium',
              style: TextStyle(color: theme.colors.mutedForeground),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _handleCancelSubscription(firebaseProvider);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colors.destructive,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Cancel Subscription'),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletPoint(FThemeData theme, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 4,
            margin: EdgeInsets.only(top: 8, right: 8),
            decoration: BoxDecoration(
              color: theme.colors.mutedForeground,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: theme.typography.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown';
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _handleCancelSubscription(
    FirebaseProvider firebaseProvider,
  ) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // SIMPLE: Just remove premium status from database
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
            'accountTier': 'free',
            'premiumExpiresAt': FieldValue.delete(),
            'subscription': FieldValue.delete(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

      // Refresh Firebase provider
      await firebaseProvider.refreshUserData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Subscription cancelled successfully'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to cancel subscription: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    }
  }

  // function to delete user account by calling the deleteUserAccount method from AuthManager
  void deleteAccount() async {
    // Ensure the user is authenticated before attempting to delete the account
    final user = FirebaseAuth.instance.currentUser;
    final authManager = Provider.of<FirebaseProvider>(context, listen: false);
    // check if user is null before calling deleteUserAccount
    // null check is important to avoid null pointer exceptions (avoid unnecessary crashes)
    if (user == null) {
      print('No user is currently logged in.');
      return;
    }

    // if is not null then proceed to delete the account
    // this will delete the user account from firebase and also remove the user data from firestore
    try {
      await authManager.deleteUserAccount();
      Navigator.of(context).pushNamedAndRemoveUntil(
        Routes.authLayout,
        (Route<dynamic> route) => false,
      );
    } catch (e) {
      print('Error deleting account: $e');
    }
  }

  // function to log out user
  // this will sign out the user from firebase and redirect to auth layout
  void logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      Navigator.of(context).pushNamedAndRemoveUntil(
        Routes.authLayout,
        (Route<dynamic> route) => false,
      );
    } on FirebaseAuthException catch (e) {
      print('Error during logout: $e');
    }
  }

  Widget _buildSubscriptionSection(
    FThemeData theme,
    FirebaseProvider firebaseProvider,
  ) {
    final userModel = firebaseProvider.userModel;
    final isPremium = userModel?.isPremiumActive ?? false;

    if (!isPremium) {
      // Show upgrade option for free users
      return Column(
        children: [
          _buildSectionHeader(theme, 'Subscription'),
          ListTile(
            leading: Icon(Icons.star_outline, color: theme.colors.primary),
            title: Text('Upgrade to Premium'),
            subtitle: Text('Unlock unlimited features'),
            trailing: Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'FREE',
                style: theme.typography.xs.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            onTap: () {
              Navigator.pop(context);
              Provider.of<NavigationProvider>(
                context,
                listen: false,
              ).setPageIndex(4);
            },
          ),
          Divider(color: theme.colors.border),
        ],
      );
    }

    // Show subscription management for premium users
    final planName = userModel?.accountTier.displayName ?? 'Premium';
    final expiryDate = userModel?.premiumExpiresAt;
    final daysRemaining = expiryDate != null
        ? expiryDate.difference(DateTime.now()).inDays
        : null;

    return Column(
      children: [
        _buildSectionHeader(theme, 'Subscription'),

        // Current plan info
        Container(
          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colors.primary.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.star, color: theme.colors.primary, size: 20),
                  SizedBox(width: 8),
                  Text(
                    planName,
                    style: theme.typography.base.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colors.primary,
                    ),
                  ),
                  Spacer(),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'ACTIVE',
                      style: theme.typography.xs.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              if (expiryDate != null) ...[
                Text(
                  'Valid until: ${_formatDate(expiryDate)}',
                  style: theme.typography.sm.copyWith(
                    color: theme.colors.mutedForeground,
                  ),
                ),
                if (daysRemaining != null && daysRemaining > 0)
                  Text(
                    '$daysRemaining days remaining',
                    style: theme.typography.sm.copyWith(
                      color: daysRemaining <= 7
                          ? Colors.orange
                          : theme.colors.mutedForeground,
                      fontWeight: daysRemaining <= 7
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
              ],
            ],
          ),
        ),

        // Cancel subscription option for premium users
        ListTile(
          leading: Icon(Icons.cancel_outlined, color: Colors.orange),
          title: Text('Cancel Subscription'),
          subtitle: Text('Return to free plan'),
          onTap: () {
            showCancelSubscriptionDialog(context, firebaseProvider);
          },
        ),

        Divider(color: theme.colors.border),
      ],
    );
  }

  Widget _buildSectionHeader(FThemeData theme, String title) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: theme.typography.sm.copyWith(
            color: theme.colors.mutedForeground,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = themeProvider.theme;

    return FScaffold(
      resizeToAvoidBottomInset: false,
      header: Padding(
        padding: const EdgeInsets.only(top: 10.0),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: const Color(0xFFDADADA), width: 1.0),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            child: FHeader.nested(
              titleAlignment: Alignment.center,
              title: Text(
                'Settings',
                style: theme.typography.xl.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.33,
                ),
              ),
              prefixes: [
                FHeaderAction.back(
                  onPress: () {
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      // main content of the settings screen
      // it is a list view to allow scrolling
      child: Material(
        child: Consumer<FirebaseProvider>(
          builder: (context, firebaseProvider, child) {
            return ListView(
              padding: EdgeInsets.only(top: 20),
              children: [
                // Account Section
                _buildSectionHeader(theme, 'Account'),
                ListTile(
                  leading: Icon(FIcons.userPen),
                  title: Text('Edit Profile'),
                  onTap: () {
                    Navigator.of(context).pushNamed(Routes.editProfile);
                  },
                ),
                ListTile(
                  leading: Icon(FIcons.keyRound),
                  title: Text('Change Password'),
                  onTap: () {
                    Navigator.of(context).pushNamed(Routes.changePassword);
                  },
                ),
                Divider(color: theme.colors.border),

                // Subscription Section - SIMPLIFIED: Only use FirebaseProvider
                _buildSubscriptionSection(theme, firebaseProvider),

                // Preferences Section
                _buildSectionHeader(theme, 'Preferences'),
                Consumer<ThemeProvider>(
                  builder: (context, themeProvider, child) {
                    final isDark =
                        themeProvider.theme.colors.brightness ==
                        Brightness.dark;
                    return SwitchListTile(
                      secondary: Icon(FIcons.moon),
                      title: Text('Dark Mode'),
                      value: isDark,
                      onChanged: (bool value) {
                        themeProvider.toggleTheme();
                      },
                    );
                  },
                ),
                Divider(color: theme.colors.border),

                // Danger Zone Section
                _buildSectionHeader(theme, 'Danger Zone'),
                ListTile(
                  leading: Icon(FIcons.userRoundX, color: Colors.red),
                  title: Text(
                    'Delete Account',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    showDeleteAccountDialog(context);
                  },
                ),
                ListTile(
                  leading: Icon(FIcons.logOut, color: Colors.red),
                  title: Text('Log Out', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    showLogoutDialog(context);
                  },
                ),

                SizedBox(height: 32), // Bottom padding
              ],
            );
          },
        ),
      ),
    );
  }
}
