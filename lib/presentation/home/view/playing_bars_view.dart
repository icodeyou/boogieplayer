import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// The little dancing bars that mark what is playing.
class PlayingBarsView extends StatefulWidget {
  const PlayingBarsView({required this.paused, required this.color, super.key});

  final bool paused;
  final Color color;

  @override
  State<PlayingBarsView> createState() => _PlayingBarsViewState();
}

class _PlayingBarsViewState extends State<PlayingBarsView>
    with SingleTickerProviderStateMixin {
  static const _height = 14.0;
  static const _barWidth = 3.0;
  static const _barCount = 3;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(PlayingBarsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paused != widget.paused) {
      _sync();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _sync() {
    if (widget.paused) {
      _controller.stop();
    } else {
      _controller.repeat();
    }
  }

  /// Height of a bar, from 0.3 to 1, each bar a third of a cycle after the
  /// one before.
  double _scale(int index) {
    final phase = (_controller.value + index / _barCount) % 1;
    final rise = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
    return 0.3 + 0.7 * Curves.easeInOut.transform(rise);
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => SizedBox(
          height: _height,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: ThemeSizes.xxxs,
            children: [
              for (var index = 0; index < _barCount; index++)
                Container(
                  width: _barWidth,
                  height: _height * _scale(index),
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: const BorderRadius.all(Radius.circular(1)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
