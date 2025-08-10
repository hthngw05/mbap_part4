import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'package:efit/src/providers/theme_provider.dart';

class NETSSuccessWidget extends StatelessWidget {
  final Map<String, dynamic> planDetails;
  final VoidCallback onContinue;

  const NETSSuccessWidget({
    Key? key,
    required this.planDetails,
    required this.onContinue,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return Container(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Success icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: theme.colors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check,
              color: theme.colors.primaryForeground,
              size: 60,
            ),
          ),

          SizedBox(height: 24),

          // Success title
          Text(
            'Payment Successful!',
            style: theme.typography.xl3.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colors.primary,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 16),

          // Success message
          Text(
            'Your premium subscription has been activated successfully.',
            style: theme.typography.lg.copyWith(
              color: theme.colors.mutedForeground,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 24),

          // Plan details
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colors.muted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colors.border),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Plan:',
                      style: theme.typography.base.copyWith(
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                    Text(
                      'eFit Premium',
                      style: theme.typography.base.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colors.foreground,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Duration:',
                      style: theme.typography.base.copyWith(
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                    Text(
                      planDetails['duration'] ?? '',
                      style: theme.typography.base.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colors.foreground,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Amount Paid:',
                      style: theme.typography.base.copyWith(
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                    Text(
                      planDetails['price'] ?? '',
                      style: theme.typography.base.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colors.foreground,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 32),

          // Benefits list
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colors.primary.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You now have access to:',
                  style: theme.typography.lg.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colors.foreground,
                  ),
                ),
                SizedBox(height: 12),
                _buildBenefitItem(theme, 'Unlimited outfit generation'),
                _buildBenefitItem(theme, 'Advanced style analytics'),
                _buildBenefitItem(theme, 'Premium wardrobe insights'),
                _buildBenefitItem(theme, 'Priority customer support'),
              ],
            ),
          ),

          SizedBox(height: 32),

          // Continue button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colors.primary,
                foregroundColor: theme.colors.primaryForeground,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                'Continue to App',
                style: theme.typography.lg.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colors.primaryForeground,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitItem(FThemeData theme, String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: theme.colors.primary, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: theme.typography.base.copyWith(
                color: theme.colors.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
