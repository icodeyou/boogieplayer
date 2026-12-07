import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/domain/entity/song.dart';
import 'package:boogieplayer/presentation/home/controller/home_controller.dart';
import 'package:boogieplayer/presentation/home/view/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHomeController extends HomeController {
  @override
  Future<List<Song>> build() async => const [
    Song(
      id: '48-all-you-can-eat',
      title: 'All You Can Eat',
      artist: 'Candye Kane',
      repertoire: Repertoire.fast,
      tempo: 48,
      durationMs: 95000,
      url: 'https://example.com/songs/48-all-you-can-eat.mp3',
    ),
    Song(
      id: '30-black-cadillac',
      title: 'Black Cadillac',
      artist: 'Joyce Green',
      repertoire: Repertoire.slow,
      tempo: 30,
      durationMs: 95000,
      url: 'https://example.com/songs/30-black-cadillac.mp3',
    ),
  ];
}

void main() {
  Future<void> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          HomeController.provider.overrideWith(_FakeHomeController.new),
        ],
        child: TranslationProvider(
          child: const MaterialApp(home: HomeScreen()),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('HomeScreen lists the songs of the starting category', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.text('Boogie Player'), findsOneWidget);
    expect(find.text('1 fast songs'), findsOneWidget);
    expect(find.text('All You Can Eat'), findsOneWidget);
    expect(find.text('Black Cadillac'), findsNothing);
  });

  testWidgets('HomeScreen shows the slow songs in a slow category', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.text('Main Class · Slow'));
    await tester.pump();

    expect(find.text('Black Cadillac'), findsOneWidget);
    expect(find.text('All You Can Eat'), findsNothing);
  });

  testWidgets('HomeScreen filters the songs with the search field', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();

    expect(find.text('All You Can Eat'), findsNothing);
    expect(find.text('No song matches “zzz”.'), findsOneWidget);
  });
}
