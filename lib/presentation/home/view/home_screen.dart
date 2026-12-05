import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: AppText.l(t.common.appName, bold: true)),
      body: Padding(
        padding: ThemeSizes.m.asInsets,
        child: Center(
          child: AppText.m(t.homeScreen.tagline, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
