import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

// this widget represents an outfit in the closet
// it displays an image of the outfit and a button to add wear count
// the wear count is static for now but can be made dynamic in the future
class OutfitWidget extends StatelessWidget {
  final int outfitNumber;
  const OutfitWidget({required this.outfitNumber});
  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);
    final imagePath = 'assets/images/outfit$outfitNumber.png';
    return FCard(
      style: FCardStyle(
        contentStyle: FCardContentStyle(
          titleTextStyle: theme.typography.xl3,
          subtitleTextStyle: theme.typography.base,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.0),
          color: theme.colors.muted,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Center(child: Image.asset(imagePath, fit: BoxFit.cover)),
            SizedBox(height: 16),
            SizedBox(
              height: 24,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                  backgroundColor: theme.colors.primaryForeground,
                  foregroundColor: theme.colors.secondaryForeground,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {},
                child: Text(
                  '+1 wear',
                  style: theme.typography.sm.copyWith(
                    color: theme.colors.secondaryForeground,
                    letterSpacing: -0.14,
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
