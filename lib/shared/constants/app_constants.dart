class AppConstants {
  // ---------------------------------------------------------------------------
  // Layout
  /// iPhone portrait aspect ratio (width / height), used to cap the app width
  /// on wide screens (web, desktop).
  static const double iphoneAspectRatio = 9 / 19.5;

  /// Background image shown behind the phone frame on web.
  static const String webBackgroundAsset =
      'assets/background/bluestone_background.jpg';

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
