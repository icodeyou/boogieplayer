import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/domain/entity/song.dart';
import 'package:boogieplayer/presentation/home/view/favorite_button.dart';
import 'package:boogieplayer/presentation/home/view/playing_bars_view.dart';
import 'package:flutter/material.dart';

/// The numbered songs of a category, as a sliver.
class SongListView extends StatelessWidget {
  const SongListView({
    required this.songs,
    required this.currentId,
    required this.playing,
    required this.onPick,
    super.key,
  });

  final List<Song> songs;

  /// The song to mark as the one being heard, if it is in this list.
  final String? currentId;
  final bool playing;
  final ValueChanged<Song> onPick;

  @override
  Widget build(BuildContext context) {
    final primary = ThemeColors.primary(context);
    return SliverList.builder(
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        return Row(
          spacing: ThemeSizes.xxs,
          children: [
            Expanded(child: _buildRow(song, index, primary)),
            FavoriteButton(song: song),
          ],
        );
      },
    );
  }

  Widget _buildRow(Song song, int index, Color primary) {
    final current = song.id == currentId;
    return InkWell(
      onTap: () => onPick(song),
      borderRadius: ThemeRadius.s.asBorderRadius,
      child: Padding(
        padding: ThemeSizes.sym(h: ThemeSizes.xxs, v: 10),
        child: Row(
          spacing: ThemeSizes.xs,
          children: [
            SizedBox(
              width: ThemeSizes.xxl,
              child: Center(
                child: current
                    ? PlayingBarsView(paused: !playing, color: primary)
                    : AppText(
                        '${index + 1}',
                        fontSize: 13,
                        color: AppColors.muted,
                        tabularFigures: true,
                      ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    song.title,
                    fontSize: ThemeFontSizes.s,
                    fontWeight: FontWeight.w600,
                    maxLines: 1,
                    color: current ? primary : null,
                  ),
                  AppText(
                    song.artist,
                    fontSize: 13,
                    maxLines: 1,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
