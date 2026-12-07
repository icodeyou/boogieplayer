import 'package:boogieplayer/core/preferences/app_preferences.dart';
import 'package:boogieplayer/core/startup/app_startup.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Synchronous access to the async dependencies initialized by [AppStartup].
/// Reading one before startup completes throws a [StateError].
class StartupProviders {
  static final appPreferences = Provider<AppPreferences>(
    (ref) => AppPreferences(
      preferences: ref.watch(AppPreferences.futureProvider).requireValue,
    ),
  );
}
