import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/presentation/home/controller/player_state.dart';
import 'package:flutter/material.dart';

/// Switches the list between all the songs of the category and its favorites,
/// each with its count.
class QueueSwitchView extends StatelessWidget {
  const QueueSwitchView({
    required this.selected,
    required this.allCount,
    required this.favoriteCount,
    required this.onSelect,
    super.key,
  });

  final PlayQueue selected;
  final int allCount;
  final int favoriteCount;
  final ValueChanged<PlayQueue> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: ThemeSizes.xxs.asInsets,
      decoration: const ShapeDecoration(
        color: AppColors.sunken,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final queue in PlayQueue.values)
            _Segment(
              queue: queue,
              count: switch (queue) {
                PlayQueue.all => allCount,
                PlayQueue.favorites => favoriteCount,
              },
              selected: queue == selected,
              onTap: () => onSelect(queue),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.queue,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final PlayQueue queue;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? ThemeColors.onBackground(context)
        : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.raised : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: ThemeSizes.xxl,
            padding: ThemeSizes.sym(h: ThemeSizes.s),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (queue == PlayQueue.favorites)
                  Icon(
                    Icons.favorite_rounded,
                    size: 14,
                    color: selected ? ThemeColors.primary(context) : foreground,
                  ),
                AppText(
                  switch (queue) {
                    PlayQueue.all => t.homeScreen.all,
                    PlayQueue.favorites => t.homeScreen.favorites,
                  },
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  maxLines: 1,
                  color: foreground,
                ),
                AppText(
                  '$count',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                  tabularFigures: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
