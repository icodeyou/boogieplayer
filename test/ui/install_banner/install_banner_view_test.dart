import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/install/install_prompt.dart';
import 'package:boogieplayer/shared/widgets/install_banner/install_banner_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeInstallPrompt implements InstallPrompt {
  _FakeInstallPrompt({this.installable = true, this.outcome});

  @override
  final bool installable;

  /// What the dialog answers. Null makes it fail.
  final InstallOutcome? outcome;

  void Function()? installed;
  int shown = 0;

  @override
  void onInstalled(void Function() callback) => installed = callback;

  @override
  Future<InstallOutcome> show() async {
    shown++;
    return outcome ?? (throw StateError('No dialog'));
  }
}

void main() {
  Future<void> pumpBanner(
    WidgetTester tester, {
    required TargetPlatform platform,
    required InstallPrompt prompt,
  }) async {
    debugDefaultTargetPlatformOverride = platform;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [InstallPrompt.provider.overrideWithValue(prompt)],
        child: TranslationProvider(
          child: MaterialApp(
            // Above the Navigator, as in the app.
            builder: (_, child) => InstallBannerView(child: child!),
            home: const Scaffold(body: Text('The app')),
          ),
        ),
      ),
    );
  }

  /// The override must be gone before the test body ends.
  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  }

  testWidgets('Android shows an Install button that opens the dialog', (
    tester,
  ) async {
    final prompt = _FakeInstallPrompt(outcome: InstallOutcome.dismissed);
    await pumpBanner(tester, platform: TargetPlatform.android, prompt: prompt);

    expect(find.text('Install Boogie Player'), findsOneWidget);
    expect(find.text('The app'), findsOneWidget);

    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();

    expect(prompt.shown, 1);
    expect(find.text('Install'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('The banner leaves once the install is accepted', (tester) async {
    final prompt = _FakeInstallPrompt(outcome: InstallOutcome.accepted);
    await pumpBanner(tester, platform: TargetPlatform.android, prompt: prompt);

    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();

    expect(find.text('Install Boogie Player'), findsNothing);
    expect(find.text('The app'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('The banner leaves when the browser reports the install', (
    tester,
  ) async {
    final prompt = _FakeInstallPrompt(outcome: InstallOutcome.dismissed);
    await pumpBanner(tester, platform: TargetPlatform.android, prompt: prompt);

    prompt.installed!();
    await tester.pumpAndSettle();

    expect(find.text('Install Boogie Player'), findsNothing);
    await leave(tester);
  });

  testWidgets('Android points at the browser menu without a dialog', (
    tester,
  ) async {
    final prompt = _FakeInstallPrompt(outcome: InstallOutcome.unavailable);
    await pumpBanner(tester, platform: TargetPlatform.android, prompt: prompt);

    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();

    expect(find.textContaining('browser menu'), findsOneWidget);
    expect(find.text('Install'), findsNothing);
    await leave(tester);
  });

  testWidgets('Android points at the browser menu when the dialog fails', (
    tester,
  ) async {
    final prompt = _FakeInstallPrompt();
    await pumpBanner(tester, platform: TargetPlatform.android, prompt: prompt);

    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();

    expect(find.textContaining('browser menu'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('iOS explains the Share step, without an Install button', (
    tester,
  ) async {
    final prompt = _FakeInstallPrompt();
    await pumpBanner(tester, platform: TargetPlatform.iOS, prompt: prompt);

    expect(find.textContaining('Tap Share'), findsOneWidget);
    expect(find.text('Install'), findsNothing);
    await leave(tester);
  });

  testWidgets('Closing hides the banner', (tester) async {
    final prompt = _FakeInstallPrompt();
    final semantics = tester.ensureSemantics();
    await pumpBanner(tester, platform: TargetPlatform.iOS, prompt: prompt);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Install Boogie Player'), findsNothing);
    expect(find.text('The app'), findsOneWidget);
    semantics.dispose();
    await leave(tester);
  });

  testWidgets('No banner once the app is installed', (tester) async {
    final prompt = _FakeInstallPrompt(installable: false);
    await pumpBanner(tester, platform: TargetPlatform.android, prompt: prompt);

    expect(find.text('Install Boogie Player'), findsNothing);
    await leave(tester);
  });

  testWidgets('No banner on a computer', (tester) async {
    final prompt = _FakeInstallPrompt();
    await pumpBanner(tester, platform: TargetPlatform.macOS, prompt: prompt);

    expect(find.text('Install Boogie Player'), findsNothing);
    await leave(tester);
  });
}
