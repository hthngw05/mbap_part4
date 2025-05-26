import 'package:efit/src/models/theme_model.dart';
import 'package:efit/theme/theme.dart';
import 'package:provider/provider.dart';

class Providers {
  Providers._();
  static final providers = [
    ChangeNotifierProvider<ThemeModel>(
      create: (_) => ThemeModel(theme: lightTheme),
    ),
  ];
}
