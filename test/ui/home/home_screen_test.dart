import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/preferences/app_preferences.dart';
import 'package:boogieplayer/core/startup/startup_providers.dart';
import 'package:boogieplayer/domain/entity/song.dart';
import 'package:boogieplayer/presentation/home/controller/home_controller.dart';
import 'package:boogieplayer/presentation/home/view/home_screen.dart';
import 'package:boogieplayer/shared/constants/pref_keys.dart';
import 'package:boogieplayer/shared/widgets/toast/toast_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  late SharedPreferences preferences;

  Future<void> pumpHome(
    WidgetTester tester, {
    List<String> favoriteIds = const [],
  }) async {
    SharedPreferences.setMockInitialValues({
      PrefKeys.favoriteSongIds: favoriteIds,
    });
    preferences = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          HomeController.provider.overrideWith(_FakeHomeController.new),
          StartupProviders.appPreferences.overrideWithValue(
            AppPreferences(preferences: preferences),
          ),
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
    expect(find.text('Favorites'), findsOneWidget);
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

  testWidgets('HomeScreen hearts a song, saves it and lists it in favorites', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Add All You Can Eat to favorites'));
    await tester.pump();

    expect(preferences.getStringList(PrefKeys.favoriteSongIds), [
      '48-all-you-can-eat',
    ]);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    expect(
      container.read(ToastController.provider)?.message,
      'Added to Favorites',
    );

    await tester.tap(find.text('Favorites'));
    await tester.pump();

    expect(find.text('All You Can Eat'), findsOneWidget);
    await tester.pump(ToastController.displayDuration);
  });

  testWidgets('HomeScreen shows an empty state when there is no favorite', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.text('Favorites'));
    await tester.pump();

    expect(find.text('No favorites yet'), findsOneWidget);
    expect(find.text('All You Can Eat'), findsNothing);

    await tester.tap(find.text('Browse all songs'));
    await tester.pump();

    expect(find.text('All You Can Eat'), findsOneWidget);
  });

  testWidgets('HomeScreen keeps a song un-hearted in favorites until the '
      'view changes', (tester) async {
    await pumpHome(tester, favoriteIds: ['48-all-you-can-eat']);

    await tester.tap(find.text('Favorites'));
    await tester.pump();
    await tester.tap(find.byTooltip('Remove All You Can Eat from favorites'));
    await tester.pump();

    expect(preferences.getStringList(PrefKeys.favoriteSongIds), isEmpty);
    expect(find.text('All You Can Eat'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pump();
    await tester.tap(find.text('Favorites'));
    await tester.pump();

    expect(find.text('All You Can Eat'), findsNothing);
    expect(find.text('No favorites yet'), findsOneWidget);
    await tester.pump(ToastController.displayDuration);
  });
}
