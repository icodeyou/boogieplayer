import 'package:boogieplayer/core/log/log.dart';
import 'package:boogieplayer/data/repository/song_repository.dart';
import 'package:boogieplayer/domain/entity/song.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The song catalog, as stored in the R2 bucket.
class HomeController extends AsyncNotifier<List<Song>> {
  static final provider = AsyncNotifierProvider<HomeController, List<Song>>(
    HomeController.new,
  );

  @override
  Future<List<Song>> build() => _load();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<List<Song>> _load() async {
    try {
      final songs = await ref.read(SongRepository.provider).getSongs();
      'Catalog loaded with ${songs.length} songs'.logInfo;
      return songs;
    } catch (error, stackTrace) {
      'Failed to load the catalog'.logError(
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
