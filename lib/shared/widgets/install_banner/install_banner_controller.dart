import 'package:boogieplayer/core/install/install_prompt.dart';
import 'package:boogieplayer/core/log/log.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the install banner says.
enum InstallBanner {
  /// Android: an Install button opens the browser's install dialog.
  install,

  /// Android, when the browser has no dialog to open: points at its menu.
  browserMenu,

  /// iOS: there is no install dialog, installing is a manual Share step.
  share,
}

/// The banner inviting a phone visitor to install the web app, null when it
/// is hidden. A dismissal is never stored: the banner is back on the next
/// visit.
class InstallBannerController extends Notifier<InstallBanner?> {
  static final provider =
      NotifierProvider<InstallBannerController, InstallBanner?>(
        InstallBannerController.new,
      );

  @override
  InstallBanner? build() {
    final prompt = ref.watch(InstallPrompt.provider);
    if (!prompt.installable) {
      return null;
    }
    prompt.onInstalled(() {
      'Web app installed'.logInfo;
      state = null;
    });
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => InstallBanner.install,
      TargetPlatform.iOS => InstallBanner.share,
      _ => null,
    };
  }

  void dismiss() => state = null;

  Future<void> install() async {
    try {
      final outcome = await ref.read(InstallPrompt.provider).show();
      switch (outcome) {
        case InstallOutcome.accepted:
          'Install accepted from the install banner'.logInfo;
          state = null;
        case InstallOutcome.dismissed:
          'Install dismissed from the install banner'.logInfo;
        case InstallOutcome.unavailable:
          'No install dialog, pointing at the browser menu'.logWarning();
          _pointAtBrowserMenu();
      }
    } catch (error, stackTrace) {
      'Install dialog failed, pointing at the browser menu'.logWarning(
        error: error,
        stackTrace: stackTrace,
      );
      _pointAtBrowserMenu();
    }
  }

  void _pointAtBrowserMenu() {
    // The banner may have been closed while the dialog was open.
    if (state != null) {
      state = InstallBanner.browserMenu;
    }
  }
}
