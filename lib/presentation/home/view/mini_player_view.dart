import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/presentation/home/controller/player_controller.dart';
import 'package:boogieplayer/presentation/home/view/player_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The bar at the bottom of the list, about what is being heard. Tapping it
/// opens the full-screen player.
class MiniPlayerView extends ConsumerWidget {
  const MiniPlayerView({required this.onOpen, super.key});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(PlayerController.provider);
    final controller = ref.read(PlayerController.provider.notifier);
    final mode = state.mode;
    final song = state.song;
    if (mode == null || song == null) {
      return const SizedBox.shrink();
    }
    final radius = const Radius.circular(ThemeSizes.s).asBorderRadius;

    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.raised,
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: ThemeSizes.xl,
            offset: Offset(0, ThemeSizes.xs),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: ThemeSizes.xs,
              right: ThemeSizes.xxs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    label: t.player.open,
                    child: InkWell(
                      onTap: onOpen,
                      borderRadius: ThemeRadius.s.asBorderRadius,
                      child: Row(
                        spacing: ThemeSizes.s,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: ThemeColors.primary(context),
                              borderRadius: ThemeRadius.s.asBorderRadius,
                            ),
                            child: AppText(
                              '${state.tempo(mode)}',
                              fontSize: ThemeFontSizes.m,
                              fontWeight: FontWeight.w800,
                              color: ThemeColors.onPrimary(context),
                              tabularFigures: true,
                              scaleText: false,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  song.title,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  maxLines: 1,
                                ),
                                AppText(
                                  state.failed
                                      ? t.player.loadError
                                      : song.artist,
                                  fontSize: 13,
                                  maxLines: 1,
                                  color: state.failed
                                      ? ThemeColors.statusError
                                      : AppColors.muted,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                PlayerIconButton(
                  icon: Icons.skip_previous_rounded,
                  label: t.player.previous,
                  onPressed: controller.previous,
                ),
                PlayerIconButton(
                  icon: state.playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  label: state.playing ? t.player.pause : t.player.play,
                  onPressed: controller.toggle,
                ),
                PlayerIconButton(
                  icon: Icons.skip_next_rounded,
                  label: t.player.next,
                  onPressed: controller.next,
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _MiniProgress(durationMs: song.durationMs),
          ),
        ],
      ),
    );
  }
}

/// The hairline at the bottom of the mini player.
class _MiniProgress extends ConsumerWidget {
  const _MiniProgress({required this.durationMs});

  final int durationMs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position =
        ref.watch(PlayerController.positionProvider).value ?? Duration.zero;
    final fraction = durationMs == 0
        ? 0.0
        : (position.inMilliseconds / durationMs).clamp(0.0, 1.0);
    return ColoredBox(
      color: AppColors.outline,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: fraction,
          child: Container(
            height: ThemeSizes.xxxs,
            color: ThemeColors.primary(context),
          ),
        ),
      ),
    );
  }
}
