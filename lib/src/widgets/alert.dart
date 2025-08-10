import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

// a reusable alert widget
// it can be used to show success, error or info messages
// can reuse across the app to maintain consistency
class Alert extends StatelessWidget {
  final String title;
  final String message;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final Color iconColor;
  final IconData icon;
  final VoidCallback? onDismiss;

  const Alert({
    Key? key,
    required this.title,
    required this.message,
    this.backgroundColor = const Color(0x3070D767),
    this.borderColor = const Color(0xFF00CC99),
    this.iconColor = Colors.black,
    this.textColor = Colors.black,
    this.icon = FIcons.check,
    this.onDismiss,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: borderColor, width: 12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 30, color: iconColor),
            const SizedBox(width: 30),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    message,
                    style: TextStyle(fontSize: 14, color: textColor),
                  ),
                ],
              ),
            ),
            if (onDismiss != null)
              GestureDetector(
                onTap: onDismiss,
                child: Icon(Icons.close, color: textColor, size: 20),
              ),
          ],
        ),
      ),
    );
  }
}
