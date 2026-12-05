import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/presentation/home/view/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('HomeScreen shows the app name and the tagline', (tester) async {
    await tester.pumpWidget(
      TranslationProvider(child: const MaterialApp(home: HomeScreen())),
    );

    expect(find.text('Boogie Player'), findsOneWidget);
    expect(find.text('Another wonderful app by Pixelita'), findsOneWidget);
  });
}
