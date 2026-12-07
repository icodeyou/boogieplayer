class AppConstants {
  // ---------------------------------------------------------------------------
  // Layout
  static const String fontFamily = 'Figtree';
  // ---------------------------------------------------------------------------
  // Network
  /// Public URL of the Cloudflare R2 bucket holding `catalog.json` and the
  /// recordings, without a trailing slash.
  static const String r2PublicUrl = String.fromEnvironment('R2_PUBLIC_URL');
  // ---------------------------------------------------------------------------
  // Player
  /// How long after a press on "previous" a second press still counts as
  /// "the song before".
  static const Duration previousAgainWindow = Duration(seconds: 3);
  // ---------------------------------------------------------------------------
}
