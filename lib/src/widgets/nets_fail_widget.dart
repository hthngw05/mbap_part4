import 'package:efit/src/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class NETSFailWidget extends StatelessWidget {
  final String errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onCancel;

  const NETSFailWidget({
    Key? key,
    required this.errorMessage,
    required this.onRetry,
    required this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return Container(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Error icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: theme.colors.error,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.close,
              color: theme.colors.errorForeground,
              size: 60,
            ),
          ),

          SizedBox(height: 24),

          // Error title
          Text(
            'Payment Failed',
            style: theme.typography.xl3.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colors.error,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 16),

          // Error message
          Text(
            errorMessage,
            style: theme.typography.lg.copyWith(
              color: theme.colors.mutedForeground,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 32),

          // Common issues section
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colors.error.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colors.error.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Common issues:',
                  style: theme.typography.lg.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colors.foreground,
                  ),
                ),
                SizedBox(height: 12),
                _buildIssueItem(theme, 'Payment timeout (5 minutes exceeded)'),
                _buildIssueItem(theme, 'Insufficient funds in account'),
                _buildIssueItem(theme, 'Network connection issues'),
                _buildIssueItem(theme, 'Bank system maintenance'),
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
                  onPressed: onRetry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colors.primary,
                    foregroundColor: theme.colors.primaryForeground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    'Try Again',
                    style: theme.typography.lg.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colors.primaryForeground,
                    ),
                  ),
                ),
              ),

              SizedBox(height: 12),

              // Cancel button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colors.mutedForeground,
                    side: BorderSide(color: theme.colors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    'Cancel',
                    style: theme.typography.lg.copyWith(
                      color: theme.colors.mutedForeground,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIssueItem(FThemeData theme, String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: theme.colors.error, size: 20),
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
