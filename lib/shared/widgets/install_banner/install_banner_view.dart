import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/shared/widgets/install_banner/install_banner_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shows the install banner above [child], which keeps the rest of the
/// screen.
class InstallBannerView extends ConsumerWidget {
  const InstallBannerView({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banner = ref.watch(InstallBannerController.provider);
    final controller = ref.read(InstallBannerController.provider.notifier);

    return Column(
      children: [
        AnimatedSize(
          duration: ThemeDurations.xxs,
          alignment: Alignment.topCenter,
          child: banner == null
              ? const SizedBox(width: double.infinity)
              : _Banner(
                  banner: banner,
                  onInstall: controller.install,
                  onClose: controller.dismiss,
                ),
        ),
        Expanded(
          // A route's modal barrier hides from screen readers everything
          // painted before it, up to the nearest semantics container. Without
          // this one, that would be the banner.
          child: Semantics(
            container: true,
            // The banner already clears the top inset when it shows.
            child: MediaQuery.removePadding(
              context: context,
              removeTop: banner != null,
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.banner,
    required this.onInstall,
    required this.onClose,
  });

  final InstallBanner banner;
  final VoidCallback onInstall;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final primary = ThemeColors.primary(context);

    // The banner lives above the Navigator, outside any Material and any
    // Overlay: it brings its own Material, and its buttons carry no tooltip.
    return Semantics(
      container: true,
      child: Material(
        color: AppColors.raised,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              ThemeSizes.m,
              ThemeSizes.xs,
              ThemeSizes.xxs,
              ThemeSizes.xs,
            ),
            child: Row(
              spacing: ThemeSizes.s,
              children: [
                Icon(
                  banner == InstallBanner.share
                      ? Icons.ios_share_rounded
                      : Icons.install_mobile_rounded,
                  size: ThemeSizes.xl,
                  color: primary,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: ThemeSizes.xxxs,
                    children: [
                      AppText(
                        t.installBanner.title,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      AppText(
                        switch (banner) {
                          InstallBanner.install => t.installBanner.message,
                          InstallBanner.browserMenu =>
                            t.installBanner.browserMenuMessage,
                          InstallBanner.share => t.installBanner.shareMessage,
                        },
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
                if (banner == InstallBanner.install)
                  Material(
                    color: primary,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onInstall,
                      child: Padding(
                        padding: ThemeSizes.sym(
                          h: ThemeSizes.m,
                          v: ThemeSizes.xs,
                        ),
                        child: AppText(
                          t.installBanner.install,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: ThemeColors.onPrimary(context),
                        ),
                      ),
                    ),
                  ),
                Semantics(
                  container: true,
                  button: true,
                  label: t.installBanner.close,
                  child: InkWell(
                    onTap: onClose,
                    customBorder: const CircleBorder(),
                    child: const SizedBox.square(
                      dimension: 44,
                      child: Icon(
                        Icons.close_rounded,
                        size: ThemeSizes.l,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
