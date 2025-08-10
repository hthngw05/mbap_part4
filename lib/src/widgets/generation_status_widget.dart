import 'package:efit/src/providers/firebase_provider.dart';
import 'package:efit/src/providers/navigation_provider.dart';
import 'package:efit/src/services/generation_tracking_service.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class GenerationStatusWidget extends StatelessWidget {
  final bool showUpgradeButton;
  final bool compact;
  final EdgeInsets? padding;

  const GenerationStatusWidget({
    Key? key,
    this.showUpgradeButton = true,
    this.compact = false,
    this.padding,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);

    return Consumer<FirebaseProvider>(
      builder: (context, firebaseProvider, child) {
        final status = GenerationTrackerService.instance.getGenerationStatus(
          context,
        );

        if (compact) {
          return _buildCompactStatus(theme, status, context);
        } else {
          return _buildFullStatus(theme, status, context);
        }
      },
    );
  }

  Widget _buildCompactStatus(
    FThemeData theme,
    GenerationStatus status,
    BuildContext context,
  ) {
    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: status.statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: status.statusColor.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.statusIcon, size: 16, color: status.statusColor),
          const SizedBox(width: 6),
          Text(
            status.statusText,
            style: theme.typography.sm.copyWith(
              color: status.statusColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullStatus(
    FThemeData theme,
    GenerationStatus status,
    BuildContext context,
  ) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colors.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: status.statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  status.statusIcon,
                  color: status.statusColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.isPremium ? 'Premium Account' : 'Free Account',
                      style: theme.typography.base.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colors.foreground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      status.isPremium
                          ? 'Unlimited outfit generations'
                          : status.statusText + ' today',
                      style: theme.typography.sm.copyWith(
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              if (!status.isPremium) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: status.statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${status.used}/${status.maxGenerations}',
                    style: theme.typography.sm.copyWith(
                      color: status.statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),

          // Progress bar for free users
          if (!status.isPremium) ...[
            const SizedBox(height: 12),
            _buildProgressBar(theme, status),
          ],

          // Upgrade button for free users
          if (!status.isPremium && showUpgradeButton) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () {
                  Provider.of<NavigationProvider>(
                    context,
                    listen: false,
                  ).setPageIndex(4);
                },
                icon: Icon(Icons.star, size: 16),
                label: const Text('Upgrade to Premium'),
                style: TextButton.styleFrom(
                  foregroundColor: theme.colors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressBar(FThemeData theme, GenerationStatus status) {
    final progress = status.maxGenerations > 0
        ? status.used / status.maxGenerations
        : 0.0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Daily Usage',
              style: theme.typography.sm.copyWith(
                color: theme.colors.mutedForeground,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              '${status.used}/${status.maxGenerations}',
              style: theme.typography.sm.copyWith(
                color: theme.colors.mutedForeground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: theme.colors.muted.withOpacity(0.3),
            valueColor: AlwaysStoppedAnimation<Color>(status.statusColor),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}

// Alternative circular progress widget for compact displays
class GenerationStatusCircle extends StatelessWidget {
  final double size;
  final bool showText;

  const GenerationStatusCircle({Key? key, this.size = 60, this.showText = true})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);

    return Consumer<FirebaseProvider>(
      builder: (context, firebaseProvider, child) {
        final status = GenerationTrackerService.instance.getGenerationStatus(
          context,
        );

        if (status.isPremium) {
          return _buildPremiumCircle(theme, status);
        } else {
          return _buildFreeUserCircle(theme, status);
        }
      },
    );
  }

  Widget _buildPremiumCircle(FThemeData theme, GenerationStatus status) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Colors.purple.shade600, Colors.blue.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(Icons.all_inclusive, color: Colors.white, size: size * 0.4),
    );
  }

  Widget _buildFreeUserCircle(FThemeData theme, GenerationStatus status) {
    final progress = status.maxGenerations > 0
        ? status.used / status.maxGenerations
        : 0.0;

    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            value: progress,
            backgroundColor: theme.colors.muted.withOpacity(0.3),
            valueColor: AlwaysStoppedAnimation<Color>(status.statusColor),
            strokeWidth: 4,
          ),
        ),
        Container(
          width: size - 8,
          height: size - 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: theme.colors.background,
          ),
          child: showText
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      status.remaining.toString(),
                      style: theme.typography.lg.copyWith(
                        fontWeight: FontWeight.w700,
                        color: status.statusColor,
                      ),
                    ),
                    Text(
                      'left',
                      style: theme.typography.xs.copyWith(
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                  ],
                )
              : Icon(
                  status.statusIcon,
                  color: status.statusColor,
                  size: size * 0.3,
                ),
        ),
      ],
    );
  }
}
