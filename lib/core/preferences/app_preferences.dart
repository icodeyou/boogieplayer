import 'package:boogieplayer/core/startup/startup_providers.dart';
import 'package:boogieplayer/shared/constants/pref_keys.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User preferences, persisted with [SharedPreferences].
/// Provider is located in [StartupProviders]
class AppPreferences {
  AppPreferences({required this._preferences});
  final SharedPreferences _preferences;

  static final futureProvider = FutureProvider<SharedPreferences>(
    (ref) => SharedPreferences.getInstance(),
    retry: (retryCount, error) => null,
  );

  Set<String> get favoriteSongIds =>
      (_preferences.getStringList(PrefKeys.favoriteSongIds) ?? []).toSet();

  Future<bool> saveFavoriteSongIds(Set<String> ids) =>
      _preferences.setStringList(PrefKeys.favoriteSongIds, ids.toList());
}
