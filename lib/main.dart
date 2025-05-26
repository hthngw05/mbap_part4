import 'package:efit/providers.dart';
import 'package:efit/src/models/theme_model.dart';
import 'package:efit/src/screens/auth_screen/auth_screen.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: Providers.providers,
      child: Builder(
        builder: (context) {
          final theme = Provider.of<ThemeModel>(context).theme;
          return MaterialApp(
            localizationsDelegates: FLocalizations.localizationsDelegates,
            supportedLocales: FLocalizations.supportedLocales,
            builder: (_, child) => FTheme(data: theme, child: child!),
            theme: theme.toApproximateMaterialTheme(),
            home: FScaffold(
              resizeToAvoidBottomInset: false,
              style: FScaffoldStyle(
                backgroundColor: theme.colors.muted,
                childPadding: EdgeInsets.zero,
                footerDecoration: BoxDecoration(),
              ),
              child: SingleChildScrollView(
                child: Column(children: [AuthScreen()]),
              ),
            ),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
