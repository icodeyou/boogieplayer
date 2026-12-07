import 'package:boogieplayer/core/install/install_prompt.dart';

InstallPrompt createInstallPrompt() => const _NoInstallPrompt();

/// Outside the web there is nothing to install: the app already is.
class _NoInstallPrompt implements InstallPrompt {
  const _NoInstallPrompt();

  @override
  bool get installable => false;

  @override
  void onInstalled(void Function() callback) {}

  @override
  Future<InstallOutcome> show() async => InstallOutcome.unavailable;
}
