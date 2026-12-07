import 'package:boogieplayer/core/install/install_prompt_stub.dart'
    if (dart.library.js_interop) 'package:boogieplayer/core/install/install_prompt_web.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How the browser's install dialog ended.
enum InstallOutcome {
  accepted,
  dismissed,

  /// The browser has no install dialog to open.
  unavailable,
}

/// Installing the web app to the home screen, as far as the browser allows
/// it. On web it is backed by `window.installPrompt`, declared in
/// `web/index.html`.
abstract interface class InstallPrompt {
  static final provider = Provider<InstallPrompt>(
    (ref) => createInstallPrompt(),
  );

  /// True in a browser tab. False once the app runs installed, and outside
  /// the web.
  bool get installable;

  /// Calls [callback] when the browser reports the app as installed.
  void onInstalled(void Function() callback);

  /// Opens the browser's install dialog and waits for the answer.
  Future<InstallOutcome> show();
}
