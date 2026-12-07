import 'dart:js_interop';

import 'package:boogieplayer/core/install/install_prompt.dart';

InstallPrompt createInstallPrompt() => _WebInstallPrompt();

@JS('installPrompt')
external _JsInstallPrompt? get _jsInstallPrompt;

extension type _JsInstallPrompt._(JSObject _) implements JSObject {
  external bool get standalone;
  external bool get installed;
  external JSFunction? get onInstalled;
  external set onInstalled(JSFunction? callback);
  external JSPromise<JSString> show();
}

class _WebInstallPrompt implements InstallPrompt {
  @override
  bool get installable {
    final prompt = _jsInstallPrompt;
    return prompt != null && !prompt.standalone && !prompt.installed;
  }

  @override
  void onInstalled(void Function() callback) =>
      _jsInstallPrompt?.onInstalled = callback.toJS;

  @override
  Future<InstallOutcome> show() async {
    final prompt = _jsInstallPrompt;
    if (prompt == null) {
      return InstallOutcome.unavailable;
    }
    final outcome = (await prompt.show().toDart).toDart;
    return InstallOutcome.values.firstWhere(
      (value) => value.name == outcome,
      orElse: () => InstallOutcome.unavailable,
    );
  }
}
