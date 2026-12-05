import 'package:boogieplayer/core/log/log.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final class RiverpodObserver extends ProviderObserver {
  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    'Error in provider ${context.provider}'.logError(
      error: error,
      stackTrace: stackTrace,
    );
  }
}
