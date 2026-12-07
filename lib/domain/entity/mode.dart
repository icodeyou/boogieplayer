import 'package:boogieplayer/domain/entity/song.dart';

/// A competition category at a given speed. It decides which tempos are
/// offered and which songs can be played: those of its repertoire.
enum Mode {
  mainSlow(
    category: 'Main Class',
    repertoire: Repertoire.slow,
    presets: [28, 29, 30],
  ),
  mainFast(
    category: 'Main Class',
    repertoire: Repertoire.fast,
    presets: [48, 49, 50, 51, 52],
  ),
  risingFast(
    category: 'Rising Star',
    repertoire: Repertoire.rising,
    presets: [44, 45, 46],
  ),
  seniorSlow(
    category: 'Senior',
    repertoire: Repertoire.slow,
    presets: [28, 29, 30],
  ),
  seniorFast(
    category: 'Senior',
    repertoire: Repertoire.fast,
    presets: [46, 47, 48],
  ),
  juniorFast(
    category: 'Junior',
    repertoire: Repertoire.fast,
    presets: [48, 49, 50, 51, 52],
  );

  const Mode({
    required this.category,
    required this.repertoire,
    required this.presets,
  });

  /// The mode shown first.
  static const start = Mode.mainFast;

  /// Official name of the category, never translated.
  final String category;
  final Repertoire repertoire;

  /// The official tempos of this category, in bars per minute.
  final List<int> presets;

  Speed get speed => repertoire.speed;
  int get minTempo => speed.minTempo;
  int get maxTempo => speed.maxTempo;
  int get defaultTempo => presets[presets.length ~/ 2];
}
