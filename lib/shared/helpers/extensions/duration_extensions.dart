extension DurationExtensions on Duration {
  /// The duration as `m:ss`.
  String get asClock {
    final seconds = inSeconds < 0 ? 0 : inSeconds;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }
}
