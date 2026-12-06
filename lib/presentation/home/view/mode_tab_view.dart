import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/domain/entity/mode.dart';
import 'package:boogieplayer/presentation/home/controller/player_controller.dart';
import 'package:boogieplayer/presentation/home/view/mode_label.dart';
import 'package:boogieplayer/presentation/home/view/playing_bars_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The row of category pills, which scrolls sideways.
class ModeTabView extends ConsumerWidget {
  const ModeTabView({
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final Mode selected;
  final ValueChanged<Mode> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playingMode = ref.watch(
      PlayerController.provider.select(
        (state) => state.song == null ? null : state.mode,
      ),
    );
    final playing = ref.watch(
      PlayerController.provider.select((state) => state.playing),
    );

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: ThemeSizes.sym(h: ThemeSizes.m, v: ThemeSizes.xxs),
        itemCount: Mode.values.length,
        separatorBuilder: (_, _) => const Gap(ThemeSizes.xs),
        itemBuilder: (context, index) {
          final mode = Mode.values[index];
          final isSelected = mode == selected;
          final foreground = isSelected
              ? ThemeColors.onSecondary(context)
              : ThemeColors.onBackground(context);
          return Material(
            color: isSelected
                ? ThemeColors.secondary(context)
                : AppColors.raised,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onSelect(mode),
              child: Padding(
                padding: ThemeSizes.sym(h: ThemeSizes.m),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: ThemeSizes.xs,
                  children: [
                    if (mode == playingMode)
                      PlayingBarsView(
                        paused: !playing,
                        color: isSelected
                            ? foreground
                            : ThemeColors.primary(context),
                      ),
                    AppText(
                      mode.label,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      maxLines: 1,
                      color: foreground,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
