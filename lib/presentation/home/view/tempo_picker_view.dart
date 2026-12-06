import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/domain/entity/mode.dart';
import 'package:boogieplayer/presentation/home/controller/player_controller.dart';
import 'package:boogieplayer/presentation/home/view/player_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The official tempos of [mode] as chips, plus a "Custom" chip that opens a
/// slider for any tempo in the range.
class TempoPickerView extends ConsumerStatefulWidget {
  const TempoPickerView({required this.mode, super.key});

  final Mode mode;

  @override
  ConsumerState<TempoPickerView> createState() => _TempoPickerViewState();
}

class _TempoPickerViewState extends ConsumerState<TempoPickerView> {
  /// Whether the free-choice slider is showing.
  bool _open = false;

  @override
  void didUpdateWidget(TempoPickerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _open = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final tempo = ref.watch(
      PlayerController.provider.select((state) => state.tempo(mode)),
    );
    final controller = ref.read(PlayerController.provider.notifier);
    final isPreset = mode.presets.contains(tempo);
    final primary = ThemeColors.primary(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(
          t.homeScreen.tempoTitle.toUpperCase(),
          fontSize: ThemeFontSizes.xs,
          bold: true,
          letterSpacing: 1.7,
          color: AppColors.muted,
          textAlign: TextAlign.start,
        ).alignedStart,
        const Gap(ThemeSizes.xs),
        Row(
          spacing: ThemeSizes.xs,
          children: [
            for (final preset in mode.presets)
              Expanded(
                flex: 10,
                child: _TempoChip(
                  label: '$preset',
                  lit: preset == tempo,
                  onPressed: () {
                    setState(() => _open = false);
                    controller.setTempo(mode, preset);
                  },
                ),
              ),
            Expanded(
              flex: 17,
              child: _TempoChip(
                label: isPreset ? t.homeScreen.customTempo : '$tempo',
                lit: !isPreset,
                accent: isPreset && _open ? primary : null,
                onPressed: () => setState(() => _open = !_open),
              ),
            ),
          ],
        ),
        if (_open) ...[
          const Gap(ThemeSizes.xs),
          Row(
            spacing: ThemeSizes.s,
            children: [
              AppText(
                '${mode.minTempo}',
                fontSize: 13,
                color: AppColors.muted,
                tabularFigures: true,
              ),
              Expanded(
                child: PlayerSlider(
                  value: tempo.toDouble(),
                  min: mode.minTempo.toDouble(),
                  max: mode.maxTempo.toDouble(),
                  divisions: mode.maxTempo - mode.minTempo,
                  onChanged: (value) =>
                      controller.setTempo(mode, value.round()),
                ),
              ),
              AppText(
                '${mode.maxTempo}',
                fontSize: 13,
                color: AppColors.muted,
                tabularFigures: true,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

extension on Widget {
  Widget get alignedStart =>
      Align(alignment: AlignmentDirectional.centerStart, child: this);
}

class _TempoChip extends StatelessWidget {
  const _TempoChip({
    required this.label,
    required this.lit,
    required this.onPressed,
    this.accent,
  });

  final String label;
  final bool lit;
  final VoidCallback onPressed;

  /// Colors the border and the text of an unlit chip.
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final primary = ThemeColors.primary(context);
    final foreground = lit
        ? ThemeColors.onPrimary(context)
        : accent ?? ThemeColors.onBackground(context);
    return Material(
      color: lit ? primary : Colors.transparent,
      shape: StadiumBorder(
        side: BorderSide(
          width: 1.5,
          color: lit ? primary : accent ?? AppColors.outline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: ThemeSizes.xxxl,
          child: Center(
            child: AppText(
              label,
              fontSize: ThemeFontSizes.s,
              bold: true,
              maxLines: 1,
              color: foreground,
              tabularFigures: true,
            ),
          ),
        ),
      ),
    );
  }
}
