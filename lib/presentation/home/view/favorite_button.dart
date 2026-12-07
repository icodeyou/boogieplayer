import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/domain/entity/song.dart';
import 'package:boogieplayer/presentation/home/controller/favorite_controller.dart';
import 'package:boogieplayer/shared/widgets/toast/toast_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The heart that adds a song to the favorites, or removes it.
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({
    required this.song,
    this.size = 44,
    this.iconSize = 22,
    this.offColor = AppColors.faint,
    super.key,
  });

  final Song song;
  final double size;
  final double iconSize;

  /// The heart colour when the song is not a favorite.
  final Color offColor;

  Future<void> _toggle(WidgetRef ref) async {
    final added = await ref
        .read(FavoriteController.provider.notifier)
        .toggle(song);
    ref.toaster.show(
      added ? t.player.addedToFavorites : t.player.removedFromFavorites,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(
      FavoriteController.provider.select((ids) => ids.contains(song.id)),
    );

    return Semantics(
      toggled: on,
      child: IconButton(
        onPressed: () => _toggle(ref),
        tooltip: on
            ? t.player.removeFavorite(title: song.title)
            : t.player.addFavorite(title: song.title),
        padding: EdgeInsets.zero,
        constraints: BoxConstraints.tightFor(width: size, height: size),
        icon: on
            // Keyed on the state, so the pop replays each time the heart
            // turns on.
            ? TweenAnimationBuilder<double>(
                key: const ValueKey(true),
                tween: Tween(begin: 0.6, end: 1),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Icon(
                  Icons.favorite_rounded,
                  size: iconSize,
                  color: ThemeColors.primary(context),
                ),
              )
            : Icon(
                Icons.favorite_border_rounded,
                key: const ValueKey(false),
                size: iconSize,
                color: offColor,
              ),
      ),
    );
  }
}
