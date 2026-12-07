import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// A round, transparent button holding one icon.
class PlayerIconButton extends StatelessWidget {
  const PlayerIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = 44,
    this.iconSize = ThemeSizes.xl,
    this.color,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final double size;
  final double iconSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      icon: Icon(icon),
      iconSize: iconSize,
      color: color ?? ThemeColors.onBackground(context),
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(width: size, height: size),
    );
  }
}

/// The filled round button that plays or pauses.
class PlayerPlayButton extends StatelessWidget {
  const PlayerPlayButton({
    required this.playing,
    required this.label,
    required this.onPressed,
    required this.size,
    required this.iconSize,
    super.key,
  });

  /// Shows the pause icon when true, the play icon otherwise.
  final bool playing;
  final String label;

  /// Null greys the button out: there is nothing to play.
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: AnimatedOpacity(
        opacity: onPressed == null ? 0.35 : 1,
        duration: ThemeDurations.xxs,
        child: Material(
          color: ThemeColors.primary(context),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: size,
              child: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: iconSize,
                color: ThemeColors.onPrimary(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
