import 'package:flutter/material.dart';
import 'package:efit/src/models/subscription_tier.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class PaymentSuccessScreen extends StatefulWidget {
  final SubscriptionTier tier;
  final double amount;
  final VoidCallback onContinue;

  const PaymentSuccessScreen({
    Key? key,
    required this.tier,
    required this.amount,
    required this.onContinue,
  }) : super(key: key);

  @override
  State<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  String get tierName => widget.tier.displayName;
  DateTime get expiryDate =>
      DateTime.now().add(Duration(days: widget.tier.durationInDays));

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: Duration(milliseconds: 600),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<Offset>(begin: Offset(0, 0.3), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutBack),
        );

    // Start animations
    _startAnimations();
  }

  void _startAnimations() async {
    await Future.delayed(Duration(milliseconds: 300));
    _fadeController.forward();

    await Future.delayed(Duration(milliseconds: 200));
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return FScaffold(
      header: FHeader.nested(
        title: Text(
          'Payment Successful',
          style: theme.typography.xl2.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: _buildMainContent(theme),
        ),
      ),
    );
  }

  Widget _buildMainContent(FThemeData theme) {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        SizedBox(height: 32),

        // Success Icon
        Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: theme.colors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(
                color: theme.colors.primary.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: Icon(
              Icons.check_circle,
              color: theme.colors.primary,
              size: 60,
            ),
          ),
        ),

        SizedBox(height: 32),

        // Success title
        Center(
          child: Text(
            'Payment Successful!',
            style: theme.typography.xl3.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colors.foreground,
            ),
            textAlign: TextAlign.center,
          ),
        ),

        SizedBox(height: 12),

        // Success subtitle
        Center(
          child: Text(
            'Welcome to eFit Premium!',
            style: theme.typography.lg.copyWith(
              color: theme.colors.primary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ),

        SizedBox(height: 32),

        // Payment details card - matches your existing card style
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.colors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colors.border.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              // Subscription tier
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Subscription Plan',
                    style: theme.typography.base.copyWith(
                      color: theme.colors.mutedForeground,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$tierName Premium',
                      style: theme.typography.sm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colors.primary,
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 16),

              // Amount paid
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Amount Paid',
                    style: theme.typography.base.copyWith(
                      color: theme.colors.mutedForeground,
                    ),
                  ),
                  Text(
                    '\$${widget.amount.toStringAsFixed(2)}',
                    style: theme.typography.lg.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colors.foreground,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 16),

              // Valid until
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Valid Until',
                    style: theme.typography.base.copyWith(
                      color: theme.colors.mutedForeground,
                    ),
                  ),
                  Text(
                    '${expiryDate.day}/${expiryDate.month}/${expiryDate.year}',
                    style: theme.typography.base.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colors.foreground,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 20),

              // Divider
              Container(height: 1, color: theme.colors.border.withOpacity(0.5)),

              SizedBox(height: 20),

              // Features unlocked header
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.auto_awesome,
                      color: theme.colors.primary,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Features Unlocked',
                    style: theme.typography.base.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colors.foreground,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 16),

              // Feature list - matches your existing list style
              _buildFeatureItem(theme, 'Unlimited outfit generation'),
              _buildFeatureItem(theme, 'Remove ads (when available)'),
              _buildFeatureItem(theme, 'Priority features access'),
            ],
          ),
        ),

        SizedBox(height: 32),

        // Continue button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: widget.onContinue,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colors.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Continue to eFit',
                  style: theme.typography.lg.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward, size: 20, color: Colors.white),
              ],
            ),
          ),
        ),

        SizedBox(height: 16),

        // Thank you message
        Center(
          child: Text(
            'Thank you for supporting sustainable fashion! 🌱',
            style: theme.typography.sm.copyWith(
              color: theme.colors.mutedForeground,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
        ),

        SizedBox(height: 32),
      ],
    );
  }

  Widget _buildFeatureItem(FThemeData theme, String feature) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: theme.colors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check, color: Colors.white, size: 14),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Text(
              feature,
              style: theme.typography.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
