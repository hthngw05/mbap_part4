import 'package:efit/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

class ThemeModel extends ChangeNotifier {
  FThemeData theme;
  ThemeModel({required this.theme});

  void setTheme(FThemeData newTheme) {
    theme = newTheme;
    notifyListeners();
  }

  FThemeData get currentTheme => theme;

  void toggleTheme() {
    if (theme == lightTheme) {
      theme = darkTheme;
    } else {
      theme = lightTheme;
    }

    notifyListeners();
  }
}
