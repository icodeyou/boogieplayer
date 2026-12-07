import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/shared/widgets/toast/toast_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Renders the global toast pill, bottom-center above the mini player. Never
/// blocks input.
class ToastLayerView extends ConsumerWidget {
  const ToastLayerView({super.key});

  /// Clears the mini player, which floats at the bottom of the home screen.
  static const double _bottom = 84;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toast = ref.watch(ToastController.provider);

    return Positioned(
      left: 0,
      right: 0,
      bottom: _bottom + MediaQuery.paddingOf(context).bottom,
      // Positioned must stay the direct child of the app's Stack. The toast
      // lives above the Navigator, outside any Material: give it one here so
      // text renders with the default style.
      child: IgnorePointer(
        child: Material(
          type: MaterialType.transparency,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: ThemeSizes.xl),
              child: AnimatedSwitcher(
                duration: ThemeDurations.xxs,
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(scale: animation, child: child),
                ),
                child: toast == null
                    ? const SizedBox.shrink()
                    : _ToastPill(
                        key: ValueKey(toast.id),
                        message: toast.message,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastPill extends StatelessWidget {
  const _ToastPill({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: ThemeSizes.m,
          vertical: ThemeSizes.xs,
        ),
        decoration: BoxDecoration(
          color: colors.inverseSurface,
          borderRadius: ThemeRadius.xl.asBorderRadius,
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: ThemeSizes.xl,
              offset: Offset(0, ThemeSizes.xs),
            ),
          ],
        ),
        child: AppText(
          message,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: colors.onInverseSurface,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
