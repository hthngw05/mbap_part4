import 'package:flutter/material.dart';
import 'package:efit/src/models/subscription_tier.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class PaymentFailureScreen extends StatefulWidget {
  final SubscriptionTier tier;
  final double amount;
  final String? errorCode;
  final bool isTimeout;
  final VoidCallback onRetry;
  final VoidCallback onCancel;

  const PaymentFailureScreen({
    Key? key,
    required this.tier,
    required this.amount,
    this.errorCode,
    this.isTimeout = false,
    required this.onRetry,
    required this.onCancel,
  }) : super(key: key);

  @override
  State<PaymentFailureScreen> createState() => _PaymentFailureScreenState();
}

class _PaymentFailureScreenState extends State<PaymentFailureScreen>
    with TickerProviderStateMixin {
  late AnimationController _shakeController;
  late AnimationController _fadeController;
  late Animation<double> _shakeAnimation;
  late Animation<double> _fadeAnimation;

  String get tierName => widget.tier.displayName;

  String get errorTitle {
    if (widget.isTimeout) return 'Payment Timeout';
    if (widget.errorCode != null) return 'Payment Failed';
    return 'Something Went Wrong';
  }

  String get errorMessage {
    if (widget.isTimeout) {
      return 'The payment session has expired. Please try again to complete your subscription.';
    }

    switch (widget.errorCode) {
      case '01':
        return 'Transaction declined by bank. Please check your account or try a different payment method.';
      case '02':
        return 'Insufficient funds. Please ensure you have enough balance and try again.';
      case '03':
        return 'Invalid card details. Please check your information and try again.';
      case '04':
        return 'Transaction limit exceeded. Please contact your bank or try again later.';
      case '05':
        return 'Payment cancelled by user.';
      default:
        return 'We encountered an issue processing your payment. Please try again or contact support if the problem persists.';
    }
  }

  Color get errorColor {
    if (widget.isTimeout) return Colors.orange;
    return Colors.red;
  }

  IconData get errorIcon {
    if (widget.isTimeout) return Icons.schedule;
    return Icons.error_outline;
  }

  @override
  void initState() {
    super.initState();

    _shakeController = AnimationController(
      duration: Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );

    _shakeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    // Start animations
    _startAnimations();
  }

  void _startAnimations() async {
    await Future.delayed(Duration(milliseconds: 200));
    _fadeController.forward();

    await Future.delayed(Duration(milliseconds: 300));
    _shakeController.forward();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return FScaffold(
      header: FHeader.nested(
        title: Text(
          'Payment Status',
          style: theme.typography.xl2.copyWith(fontWeight: FontWeight.w600),
        ),
        prefixes: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: theme.colors.foreground),
            onPressed: widget.onCancel,
          ),
        ],
      ),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: _buildMainContent(theme),
      ),
    );
  }

  Widget _buildMainContent(FThemeData theme) {
    final bool isDark = theme.colors.brightness == Brightness.dark;
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        SizedBox(height: 32),

        // Error Icon with shake animation
        Center(
          child: AnimatedBuilder(
            animation: _shakeAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(
                  20 * _shakeAnimation.value * (1 - _shakeAnimation.value) * 4,
                  0,
                ),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: errorColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: errorColor.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: Icon(errorIcon, color: errorColor, size: 60),
                ),
              );
            },
          ),
        ),

        SizedBox(height: 32),

        // Error title
        Center(
          child: Text(
            errorTitle,
            style: theme.typography.xl3.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colors.foreground, // Use theme foreground
            ),
            textAlign: TextAlign.center,
          ),
        ),

        SizedBox(height: 16),

        // Error message card
        Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: errorColor.withOpacity(
              theme.colors.brightness == Brightness.dark ? 0.15 : 0.1,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: errorColor.withOpacity(
                theme.colors.brightness == Brightness.dark ? 0.3 : 0.2,
              ),
              width: 1,
            ),
          ),
          child: Text(
            errorMessage,
            style: theme.typography.base.copyWith(
              color: theme.colors.mutedForeground, // Use theme mutedForeground
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ),

        SizedBox(height: 32),

        // Payment details card - theme-aware styling
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colors.brightness == Brightness.dark
                ? theme
                      .colors
                      .secondary // Your dark theme: Color(0xFF2C2C2E)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.colors.border, // Your theme's border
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
          child: Column(
            children: [
              Text(
                'Payment Details',
                style: theme.typography.base.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Subscription Plan',
                    style: theme.typography.sm.copyWith(
                      color: isDark ? Color(0xFFAEAEB2) : Colors.grey[600],
                    ),
                  ),
                  Text(
                    '$tierName Premium',
                    style: theme.typography.sm.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Amount',
                    style: theme.typography.sm.copyWith(
                      color: isDark ? Color(0xFFAEAEB2) : Colors.grey[600],
                    ),
                  ),
                  Text(
                    '\$${widget.amount.toStringAsFixed(2)}',
                    style: theme.typography.sm.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
              if (widget.errorCode != null) ...[
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Error Code',
                      style: theme.typography.sm.copyWith(
                        color: theme
                            .colors
                            .mutedForeground, // Use theme mutedForeground
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: errorColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.errorCode!,
                        style: theme.typography.xs.copyWith(
                          fontWeight: FontWeight.w600,
                          color: errorColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        SizedBox(height: 24),

        // Help section card - theme-aware styling
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colors.primary.withOpacity(
              theme.colors.brightness == Brightness.dark ? 0.15 : 0.1,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colors.primary.withOpacity(
                theme.colors.brightness == Brightness.dark ? 0.3 : 0.2,
              ),
            ),
          ),
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.help_outline,
                  color: theme.colors.primary,
                  size: 24,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Need Help?',
                style: theme.typography.base.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colors.foreground, // Use theme foreground
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Contact our support team if you continue experiencing issues.',
                style: theme.typography.sm.copyWith(
                  color:
                      theme.colors.mutedForeground, // Use theme mutedForeground
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),

        SizedBox(height: 32),

        // Action buttons
        Column(
          children: [
            // Retry button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: widget.onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: errorColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.refresh, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Try Again',
                      style: theme.typography.base.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 12),

            // Cancel button
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: widget.onCancel,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: theme.colors.border, // Use theme border
                    ),
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: theme.typography.base.copyWith(
                    color: theme
                        .colors
                        .mutedForeground, // Use theme mutedForeground
                  ),
                ),
              ),
            ),

            SizedBox(height: 12),

            // Contact support button
            TextButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text('Contact Support'),
                    content: Text(
                      'You can reach our support team at:\n\n'
                      'Email: support@efit.app\n'
                      'Phone: +1 (555) 123-4567\n\n'
                      'Please include error code: ${widget.errorCode ?? 'UNKNOWN'}',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('OK'),
                      ),
                    ],
                  ),
                );
              },
              icon: Icon(
                Icons.support_agent,
                size: 18,
                color: theme.colors.primary,
              ),
              label: Text(
                'Contact Support',
                style: theme.typography.sm.copyWith(
                  color: theme.colors.primary,
                ),
              ),
            ),
          ],
        ),

        SizedBox(height: 24),
      ],
    );
  }
}
