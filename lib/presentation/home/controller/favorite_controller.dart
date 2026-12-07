import 'package:boogieplayer/core/log/log.dart';
import 'package:boogieplayer/core/startup/startup_providers.dart';
import 'package:boogieplayer/domain/entity/song.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The ids of the favorite songs, saved on the device.
///
/// A favorite belongs to the song, so it shows in every category of its
/// repertoire.
class FavoriteController extends Notifier<Set<String>> {
  static final provider = NotifierProvider<FavoriteController, Set<String>>(
    FavoriteController.new,
  );

  @override
  Set<String> build() =>
      ref.watch(StartupProviders.appPreferences).favoriteSongIds;

  /// Returns whether the song is a favorite afterwards.
  Future<bool> toggle(Song song) async {
    final previous = state;
    final added = !previous.contains(song.id);
    state = added
        ? {...previous, song.id}
        : previous.where((id) => id != song.id).toSet();
    try {
      final saved = await ref
          .read(StartupProviders.appPreferences)
          .saveFavoriteSongIds(state);
      if (!saved) {
        throw StateError('SharedPreferences refused the write');
      }
      'Song ${song.id} ${added ? 'added to' : 'removed from'} favorites'
          .logInfo;
    } catch (error, stackTrace) {
      'Failed to save favorite song ${song.id}, rolled back'.logWarning(
        error: error,
        stackTrace: stackTrace,
      );
      state = previous;
      return !added;
    }
    return added;
  }
}
