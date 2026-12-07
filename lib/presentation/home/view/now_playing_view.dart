import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/domain/entity/song.dart';
import 'package:boogieplayer/presentation/home/controller/player_controller.dart';
import 'package:boogieplayer/presentation/home/controller/player_state.dart';
import 'package:boogieplayer/presentation/home/view/favorite_button.dart';
import 'package:boogieplayer/presentation/home/view/mode_label.dart';
import 'package:boogieplayer/presentation/home/view/player_button.dart';
import 'package:boogieplayer/presentation/home/view/player_slider.dart';
import 'package:boogieplayer/presentation/home/view/tempo_picker_view.dart';
import 'package:boogieplayer/shared/helpers/extensions/duration_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The full-screen player, about what is being heard.
class NowPlayingView extends ConsumerWidget {
  const NowPlayingView({required this.onClose, super.key});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(PlayerController.provider);
    final controller = ref.read(PlayerController.provider.notifier);
    final mode = state.mode;
    final song = state.song;
    if (mode == null || song == null) {
      return const SizedBox.shrink();
    }
    final primary = ThemeColors.primary(context);
    final onPrimary = ThemeColors.onPrimary(context);
    final shuffleColor = state.shuffle ? primary : AppColors.muted;
    final tempoSize = (MediaQuery.sizeOf(context).height * 0.17)
        .clamp(72, 136)
        .toDouble();

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.sheetGlow, ThemeColors.background(context)],
          stops: const [0, 0.55],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            ThemeSizes.xl,
            ThemeSizes.s,
            ThemeSizes.xl,
            28,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Transform.translate(
                    offset: const Offset(-ThemeSizes.xs, 0),
                    child: PlayerIconButton(
                      icon: Icons.keyboard_arrow_down_rounded,
                      label: t.player.close,
                      onPressed: onClose,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppText(
                          mode.label.toUpperCase(),
                          fontSize: ThemeFontSizes.xs,
                          bold: true,
                          letterSpacing: 1.7,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          color: AppColors.muted,
                        ),
                        if (state.queue == PlayQueue.favorites)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: ThemeSizes.xxs,
                            children: [
                              Icon(
                                Icons.favorite_rounded,
                                size: ThemeSizes.s,
                                color: primary,
                              ),
                              AppText(
                                t.player.fromFavorites,
                                fontSize: ThemeFontSizes.xs,
                                fontWeight: FontWeight.w600,
                                maxLines: 1,
                                color: primary,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const Gap(36),
                ],
              ),
              const Gap(ThemeSizes.s),
              Expanded(
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 96),
                  decoration: BoxDecoration(
                    borderRadius: const Radius.circular(
                      ThemeSizes.xl,
                    ).asBorderRadius,
                    gradient: RadialGradient(
                      center: const Alignment(-0.6, -0.8),
                      radius: 1.2,
                      colors: [AppColors.artLight, primary, AppColors.artDark],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppText(
                          '${state.tempo(mode)}',
                          fontSize: tempoSize,
                          fontWeight: FontWeight.w800,
                          height: 0.9,
                          letterSpacing: -tempoSize * 0.05,
                          color: onPrimary,
                          tabularFigures: true,
                          scaleText: false,
                        ),
                        const Gap(ThemeSizes.xs),
                        AppText(
                          t.player.barsPerMinute.toUpperCase(),
                          fontSize: ThemeFontSizes.xs,
                          bold: true,
                          letterSpacing: 2.4,
                          color: onPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Gap(ThemeSizes.xl),
              Row(
                spacing: ThemeSizes.s,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText.l(song.title, bold: true, maxLines: 1),
                        AppText(
                          state.failed ? t.player.loadError : song.artist,
                          fontSize: ThemeFontSizes.s,
                          maxLines: 1,
                          color: state.failed
                              ? ThemeColors.statusError
                              : AppColors.muted,
                        ),
                      ],
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(ThemeSizes.xs, 0),
                    child: FavoriteButton(
                      song: song,
                      size: 48,
                      iconSize: 28,
                      offColor: ThemeColors.onBackground(context),
                    ),
                  ),
                ],
              ),
              const Gap(ThemeSizes.s),
              _SeekBar(song: song, rate: state.rate),
              const Gap(ThemeSizes.xxs),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 28,
                children: [
                  PlayerIconButton(
                    icon: Icons.skip_previous_rounded,
                    label: t.player.previous,
                    onPressed: controller.previous,
                    size: 56,
                    iconSize: ThemeSizes.xxl,
                  ),
                  PlayerPlayButton(
                    playing: state.playing,
                    label: state.playing ? t.player.pause : t.player.play,
                    onPressed: controller.toggle,
                    size: 72,
                    iconSize: 36,
                  ),
                  PlayerIconButton(
                    icon: Icons.skip_next_rounded,
                    label: t.player.next,
                    onPressed: controller.next,
                    size: 56,
                    iconSize: ThemeSizes.xxl,
                  ),
                ],
              ),
              const Gap(ThemeSizes.m),
              Material(
                color: Colors.transparent,
                shape: StadiumBorder(
                  side: BorderSide(
                    width: 1.5,
                    color: state.shuffle ? primary : AppColors.outline,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: controller.toggleShuffle,
                  child: Padding(
                    padding: ThemeSizes.sym(h: ThemeSizes.m, v: ThemeSizes.xs),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: ThemeSizes.xs,
                      children: [
                        Icon(
                          Icons.shuffle_rounded,
                          size: ThemeSizes.m,
                          color: shuffleColor,
                        ),
                        AppText(
                          state.shuffle
                              ? t.player.shuffleOn
                              : t.player.shuffleOff,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: shuffleColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Gap(ThemeSizes.l),
              TempoPickerView(mode: mode),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeekBar extends ConsumerStatefulWidget {
  const _SeekBar({required this.song, required this.rate});

  final Song song;

  /// How many times faster than recorded the song is played: the times shown
  /// are the ones heard at the current tempo.
  final double rate;

  @override
  ConsumerState<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<_SeekBar> {
  /// Where the thumb is held while dragging, before the song follows.
  double? _dragged;

  @override
  Widget build(BuildContext context) {
    final song = widget.song;
    final position =
        ref.watch(PlayerController.positionProvider).value ?? Duration.zero;
    final played = song.durationMs == 0
        ? 0.0
        : (position.inMilliseconds / song.durationMs).clamp(0.0, 1.0);
    final fraction = _dragged ?? played;
    final total = song.duration * (1 / widget.rate);

    return Column(
      children: [
        PlayerSlider(
          value: fraction,
          onChanged: (value) => setState(() => _dragged = value),
          onChangeEnd: (value) async {
            await ref.read(PlayerController.provider.notifier).seek(value);
            if (mounted) {
              setState(() => _dragged = null);
            }
          },
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AppText(
              (total * fraction).asClock,
              fontSize: 13,
              color: AppColors.muted,
              tabularFigures: true,
            ),
            AppText(
              total.asClock,
              fontSize: 13,
              color: AppColors.muted,
              tabularFigures: true,
            ),
          ],
        ),
      ],
    );
  }
}
