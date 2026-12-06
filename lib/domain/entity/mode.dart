import 'package:boogieplayer/domain/entity/song.dart';

/// A competition category at a given speed. It only decides which tempos are
/// offered: any fast song can be played in any fast mode, same for slow.
enum Mode {
  mainSlow(category: 'Main Class', speed: Speed.slow, presets: [28, 29, 30]),
  mainFast(
    category: 'Main Class',
    speed: Speed.fast,
    presets: [48, 49, 50, 51, 52],
  ),
  risingFast(category: 'Rising Star', speed: Speed.fast, presets: [44, 45, 46]),
  seniorSlow(category: 'Senior', speed: Speed.slow, presets: [28, 29, 30]),
  seniorFast(category: 'Senior', speed: Speed.fast, presets: [46, 47, 48]),
  juniorFast(
    category: 'Junior',
    speed: Speed.fast,
    presets: [48, 49, 50, 51, 52],
  );

  const Mode({
    required this.category,
    required this.speed,
    required this.presets,
  });

  /// The mode shown first.
  static const start = Mode.mainFast;

  /// Official name of the category, never translated.
  final String category;
  final Speed speed;

  /// The official tempos of this category, in bars per minute.
  final List<int> presets;

  int get minTempo => speed.minTempo;
  int get maxTempo => speed.maxTempo;
  int get defaultTempo => presets[presets.length ~/ 2];
}
