import 'package:efit/src/providers/firebase_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'dart:convert';

class AvatarWidget extends StatelessWidget {
  const AvatarWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);
    return Consumer<FirebaseProvider>(
      builder: (context, firebaseProvider, child) {
        final user = FirebaseAuth.instance.currentUser;
        final userModel = firebaseProvider.userModel;
        final profilePictureData = firebaseProvider.profilePictureData;
        final hasProfilePicture =
            profilePictureData != null && profilePictureData.isNotEmpty;

        String getUserName() {
          if (userModel?.displayName != null &&
              userModel!.displayName!.isNotEmpty) {
            return userModel!.displayName!;
          }
          if (user?.displayName != null && user!.displayName!.isNotEmpty) {
            return user!.displayName!;
          }
          if (user?.email != null && user!.email!.isNotEmpty) {
            return user!.email!.split('@')[0];
          }
          return 'User';
        }

        return FHeaderAction(
          icon: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: theme.colors.primary.withOpacity(0.3),
                width: 3,
              ),
            ),
            child: ClipOval(
              child: hasProfilePicture
                  ? Image.memory(
                      base64Decode(profilePictureData.split(',')[1]),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildDefaultAvatar(theme, getUserName());
                      },
                    )
                  : _buildDefaultAvatar(theme, getUserName()),
            ),
          ),
          onPress: () => showUserMenu(context),
        );
      },
    );
  }

  Widget _buildDefaultAvatar(FThemeData theme, String userName) {
    return Container(
      color: theme.colors.primary,
      child: Center(
        child: Text(
          _getInitials(userName),
          style: theme.typography.xl.copyWith(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  // Get user initials for fallback
  String _getInitials(String name) {
    final words = name.trim().split(' ');
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    } else if (words.isNotEmpty && words[0].isNotEmpty) {
      return words[0][0].toUpperCase();
    }
    return 'U';
  }

  void showUserMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => UserMenuWidget(),
    );
  }
}

class UserMenuWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);

    return Consumer<FirebaseProvider>(
      builder: (context, firebaseProvider, child) {
        final user = FirebaseAuth.instance.currentUser;
        final userModel = firebaseProvider.userModel;
        final profilePictureData = firebaseProvider.profilePictureData;
        final hasProfilePicture =
            profilePictureData != null && profilePictureData.isNotEmpty;

        // FIXED: Use correct property name
        final isPremium = userModel?.isPremiumActive ?? false;

        // Generation info
        final remainingGenerations = firebaseProvider.remainingGenerations;
        final maxGenerations = userModel?.maxDailyGenerations ?? 3;
        final canGenerate = firebaseProvider.canGenerateOutfit;

        // Get user display name
        String getUserName() {
          if (userModel?.displayName != null &&
              userModel!.displayName!.isNotEmpty) {
            return userModel.displayName!;
          }
          if (user?.displayName != null && user!.displayName!.isNotEmpty) {
            return user.displayName!;
          }
          if (user?.email != null && user!.email!.isNotEmpty) {
            return user.email!.split('@')[0];
          }
          return 'User';
        }

        String getSubscriptionDisplayName() {
          if (isPremium) {
            return userModel?.accountTier.displayName ?? 'Premium';
          }
          return 'Free';
        }

        // FIXED: Calculate days remaining from premiumExpiresAt
        int? getDaysRemaining() {
          final expiryDate = userModel?.premiumExpiresAt;
          if (expiryDate == null) return null;

          final now = DateTime.now();
          if (expiryDate.isBefore(now)) return 0;

          return expiryDate.difference(now).inDays;
        }

        return Container(
          decoration: BoxDecoration(
            color: theme.colors.background,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colors.muted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // User profile section
              Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Avatar with profile picture support
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.colors.primary.withOpacity(0.3),
                          width: 3,
                        ),
                      ),
                      child: ClipOval(
                        child: hasProfilePicture
                            ? Image.memory(
                                base64Decode(profilePictureData.split(',')[1]),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return _buildDefaultAvatar(
                                    theme,
                                    getUserName(),
                                  );
                                },
                              )
                            : _buildDefaultAvatar(theme, getUserName()),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // User name
                    Text(
                      getUserName(),
                      style: theme.typography.xl.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colors.foreground,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Account status badge with real tier
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: isPremium
                            ? LinearGradient(
                                colors: [
                                  Colors.yellow.shade700,
                                  Colors.orange.shade400,
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              )
                            : null,
                        color: isPremium ? null : theme.colors.muted,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isPremium)
                            Icon(
                              Icons.diamond_outlined,
                              size: 16,
                              color: Colors.white,
                            ),
                          if (isPremium) const SizedBox(width: 4),
                          Text(
                            getSubscriptionDisplayName(),
                            style: theme.typography.sm.copyWith(
                              color: isPremium
                                  ? Colors.white
                                  : theme.colors.mutedForeground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (user?.email != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        user!.email!,
                        style: theme.typography.sm.copyWith(
                          color: theme.colors.mutedForeground,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _buildGenerationStatusCard(
                      theme,
                      isPremium,
                      remainingGenerations,
                      maxGenerations,
                      canGenerate,
                    ),

                    // FIXED: Properly calculate and display days remaining
                    if (isPremium) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colors.muted.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          () {
                            final daysRemaining = getDaysRemaining();
                            if (daysRemaining != null) {
                              if (daysRemaining <= 0) {
                                return 'Subscription expired';
                              } else if (daysRemaining == 1) {
                                return '1 day remaining';
                              } else {
                                return '$daysRemaining days remaining';
                              }
                            }
                            return 'Active subscription';
                          }(),
                          style: theme.typography.xs.copyWith(
                            color: () {
                              final daysRemaining = getDaysRemaining();
                              if (daysRemaining != null && daysRemaining <= 7) {
                                return Colors
                                    .orange; // Warning color for expiring soon
                              }
                              return theme.colors.mutedForeground;
                            }(),
                            fontWeight: () {
                              final daysRemaining = getDaysRemaining();
                              if (daysRemaining != null && daysRemaining <= 7) {
                                return FontWeight
                                    .w600; // Bold for expiring soon
                              }
                              return FontWeight.normal;
                            }(),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Divider
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                color: theme.colors.border.withOpacity(0.5),
              ),

              // Menu options
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildMenuItem(
                      context,
                      icon: Icons.settings_outlined,
                      title: 'Settings',
                      subtitle: 'Manage your preferences',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/settings-screen');
                      },
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.logout,
                      title: 'Log Out',
                      subtitle: 'Sign out of your account',
                      isDestructive: true,
                      onTap: () {
                        Navigator.pop(context);
                        _showLogoutDialog(context);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGenerationStatusCard(
    FThemeData theme,
    bool isPremium,
    int remainingGenerations,
    int maxGenerations,
    bool canGenerate,
  ) {
    if (isPremium) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.purple.shade600, Colors.blue.shade600],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.all_inclusive, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              'Unlimited Generations',
              style: theme.typography.sm.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    } else {
      // Free user generation status
      Color statusColor;
      IconData statusIcon;
      String statusText;

      if (!canGenerate) {
        statusColor = Colors.red;
        statusIcon = Icons.block;
        statusText = 'No generations left today';
      } else if (remainingGenerations <= 1) {
        statusColor = Colors.orange;
        statusIcon = Icons.warning_amber;
        statusText = '$remainingGenerations generation left today';
      } else {
        statusColor = theme.colors.primary;
        statusIcon = Icons.auto_awesome;
        statusText = '$remainingGenerations generations left today';
      }

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: statusColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: statusColor.withOpacity(0.3), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(statusIcon, size: 16, color: statusColor),
            const SizedBox(width: 6),
            Text(
              statusText,
              style: theme.typography.sm.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildDefaultAvatar(FThemeData theme, String userName) {
    return Container(
      color: theme.colors.primary,
      child: Center(
        child: Text(
          _getInitials(userName),
          style: theme.typography.xl.copyWith(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final words = name.trim().split(' ');
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    } else if (words.isNotEmpty && words[0].isNotEmpty) {
      return words[0][0].toUpperCase();
    }
    return 'U';
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final theme = FTheme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colors.border.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDestructive
                        ? theme.colors.destructive.withOpacity(0.1)
                        : theme.colors.muted.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: isDestructive
                        ? theme.colors.destructive
                        : theme.colors.mutedForeground,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.typography.base.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isDestructive
                              ? theme.colors.destructive
                              : theme.colors.foreground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.typography.sm.copyWith(
                          color: theme.colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: theme.colors.mutedForeground,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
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
              await _performLogout(context);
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

  Future<void> _performLogout(BuildContext context) async {
    try {
      // Use FirebaseProvider logout method instead of direct Firebase call
      await Provider.of<FirebaseProvider>(context, listen: false).logout();

      // Navigate to login screen and clear navigation stack
      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/login', // Adjust this route name to match your login screen
          (route) => false,
        );
      }
    } catch (e) {
      // Show error if logout fails
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to log out: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
