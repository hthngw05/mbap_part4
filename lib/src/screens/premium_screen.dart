import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/models/user_model.dart';
import 'package:efit/src/models/subscription_tier.dart';
import 'package:efit/src/services/user_service.dart';
import 'package:efit/src/screens/payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PremiumScreen extends StatefulWidget {
  @override
  _PremiumScreenState createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  final UserService _userService = UserService();
  SubscriptionTier? selectedTier;
  bool isProcessingPayment = false;
  User? currentUser = FirebaseAuth.instance.currentUser;

  void handlePaymentSuccess(SubscriptionTier tier) async {
    debugPrint('🎉 Payment success callback triggered for tier: $tier');

    if (currentUser == null) {
      debugPrint('❌ No current user found');
      _showSnackBar('Please log in to activate subscription', Colors.red);
      return;
    }

    try {
      setState(() {
        isProcessingPayment = true;
      });

      DateTime expiryDate = DateTime.now().add(
        Duration(days: tier.durationInDays),
      );
      AccountTier accountTier = AccountTier.premium;

      await _userService.updateAccountTier(
        currentUser!.uid,
        accountTier,
        expiresAt: expiryDate,
      );

      _showSnackBar(
        'Premium subscription activated successfully!',
        Colors.green,
      );
      Navigator.of(context).pop();
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('❌ Error updating account tier: $e');
      _showSnackBar('Failed to activate subscription: $e', Colors.red);
    } finally {
      if (mounted) {
        setState(() {
          isProcessingPayment = false;
          selectedTier = null;
        });
      }
    }
  }

  void _showSnackBar(String message, Color backgroundColor) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  void initiatePayment(SubscriptionTier tier) {
    debugPrint('💳 Initiating payment for tier: $tier');

    setState(() {
      selectedTier = tier;
    });

    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => PaymentScreen(
              tier: tier,
              onPaymentSuccess: () => handlePaymentSuccess(tier),
            ),
          ),
        )
        .then((_) {
          if (mounted) {
            setState(() {
              selectedTier = null;
            });
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    if (isProcessingPayment) {
      return FScaffold(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(theme.colors.primary),
              ),
              SizedBox(height: 24),
              Text(
                'Activating your premium subscription...',
                style: theme.typography.lg.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Please wait while we update your account',
                style: theme.typography.base.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return FScaffold(
      childPad: false,
      header: FHeader.nested(
        titleAlignment: Alignment.center,
        title: Text(
          'Premium',
          style: theme.typography.xl3.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.33,
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Hero section with image
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: theme.colors.muted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(16),
              image: DecorationImage(
                image: AssetImage('assets/images/premium_screen.png'),
                fit: BoxFit.cover,
                onError: (error, stackTrace) {},
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                ),
              ),
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colors.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'PREMIUM',
                      style: theme.typography.xs.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Unlock Premium Features',
                    style: theme.typography.xl2.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 24),

          // Premium features section
          Text(
            'Premium Features',
            style: theme.typography.lg.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colors.foreground,
            ),
          ),
          SizedBox(height: 16),

          // Feature cards with MUCH better contrast for both themes
          _buildFeatureCard(
            theme,
            Icons.auto_awesome,
            'Unlimited Outfit Generation',
            'Remove the daily limit on outfit generation',
            theme.colors.primary,
          ),
          SizedBox(height: 12),
          _buildFeatureCard(
            theme,
            Icons.block,
            'Remove Ads',
            'Enjoy an ad-free experience (when ads are added)',
            Color(0xFF2196F3), // Blue
          ),
          SizedBox(height: 12),
          _buildFeatureCard(
            theme,
            Icons.star_outline,
            'Priority Features',
            'Get early access to new features and updates',
            Color(0xFFFF9800), // Orange
          ),

          SizedBox(height: 32),

          // Subscription plans section
          Text(
            'Choose Your Plan',
            style: theme.typography.lg.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colors.foreground,
            ),
          ),
          SizedBox(height: 16),

          // Monthly plan with better contrast
          _buildSubscriptionCard(
            theme,
            SubscriptionTier.monthly,
            isRecommended: false,
          ),

          SizedBox(height: 12),

          // Yearly plan with badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              _buildSubscriptionCard(
                theme,
                SubscriptionTier.yearly,
                isRecommended: true,
              ),
              // Recommended badge
              Positioned(
                top: -8,
                right: 12,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colors.destructive,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    'SAVE 25%',
                    style: theme.typography.xs.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 24),

          // Terms text
          Text(
            'By subscribing, you agree to our Terms of Service and Privacy Policy. Subscription automatically renews unless cancelled.',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(
    FThemeData theme,
    IconData icon,
    String title,
    String description,
    Color iconColor,
  ) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        // Use proper theme colors
        color: theme.colors.brightness == Brightness.dark
            ? theme
                  .colors
                  .secondary // Your dark theme: Color(0xFF2C2C2E)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colors.border, // Your theme's border color
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(
              theme.colors.brightness == Brightness.dark ? 0.3 : 0.06,
            ),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.typography.base.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colors.foreground, // Use theme foreground
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  description,
                  style: theme.typography.sm.copyWith(
                    color: theme
                        .colors
                        .mutedForeground, // Your theme's mutedForeground
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionCard(
    FThemeData theme,
    SubscriptionTier tier, {
    required bool isRecommended,
  }) {
    final isSelected = selectedTier == tier;
    final isLoading = isSelected && selectedTier != null;

    return GestureDetector(
      onTap: selectedTier == null ? () => initiatePayment(tier) : null,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200),
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          // Use proper theme colors
          color: theme.colors.brightness == Brightness.dark
              ? (isRecommended
                    ? theme.colors.secondary
                    : theme.colors.background)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRecommended ? theme.colors.primary : theme.colors.border,
            width: isRecommended ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isRecommended
                  ? theme.colors.primary.withOpacity(0.15)
                  : Colors.black.withOpacity(
                      theme.colors.brightness == Brightness.dark ? 0.3 : 0.06,
                    ),
              blurRadius: isRecommended ? 12 : 8,
              offset: Offset(0, isRecommended ? 4 : 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tier.displayName,
                      style: theme.typography.xl.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colors.foreground, // Use theme foreground
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      tier.period,
                      style: theme.typography.sm.copyWith(
                        color: theme
                            .colors
                            .mutedForeground, // Use theme mutedForeground
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      tier.priceString,
                      style: theme.typography.xl2.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colors.primary,
                      ),
                    ),
                    if (tier == SubscriptionTier.yearly)
                      Text(
                        'Save \$9.89',
                        style: theme.typography.xs.copyWith(
                          color: theme.colors.destructive,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ],
            ),

            SizedBox(height: 16),

            // Subscribe button with theme-appropriate styling
            Container(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: selectedTier == null
                    ? () => initiatePayment(tier)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isRecommended
                      ? theme.colors.primary
                      : (theme.colors.brightness == Brightness.dark
                            ? theme.colors.border
                            : Colors.grey[100]),
                  foregroundColor: isRecommended
                      ? Colors.white
                      : theme.colors.foreground,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                  side:
                      !isRecommended &&
                          theme.colors.brightness == Brightness.light
                      ? BorderSide(color: theme.colors.border, width: 1)
                      : null,
                ),
                child: isLoading
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isRecommended ? Colors.white : theme.colors.primary,
                          ),
                        ),
                      )
                    : Text(
                        'Subscribe Now',
                        style: theme.typography.base.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
