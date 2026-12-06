import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/domain/entity/mode.dart';
import 'package:boogieplayer/domain/entity/song.dart';

extension ModeLabel on Mode {
  String get label {
    final speedLabel = switch (speed) {
      Speed.slow => t.speed.slow,
      Speed.fast => t.speed.fast,
    };
    return '$category · $speedLabel';
  }
}
