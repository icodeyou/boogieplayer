import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// A thin slider with a lit track up to the thumb.
class PlayerSlider extends StatelessWidget {
  const PlayerSlider({
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
    super.key,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;
  final int? divisions;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 28,
      child: SliderTheme(
        data: SliderThemeData(
          trackHeight: ThemeSizes.xxs,
          activeTrackColor: ThemeColors.primary(context),
          inactiveTrackColor: AppColors.outline,
          thumbColor: ThemeColors.onBackground(context),
          thumbShape: const RoundSliderThumbShape(
            enabledThumbRadius: ThemeSizes.xs,
            elevation: 0,
            pressedElevation: 0,
          ),
          overlayShape: SliderComponentShape.noOverlay,
          activeTickMarkColor: Colors.transparent,
          inactiveTickMarkColor: Colors.transparent,
        ),
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      ),
    );
  }
}
