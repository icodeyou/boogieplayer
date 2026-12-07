import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/riverpod/riverpod_observers.dart';
import 'package:boogieplayer/core/routing/router.dart';
import 'package:boogieplayer/core/startup/app_startup_widget.dart';
import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/shared/constants/app_constants.dart';
import 'package:boogieplayer/shared/widgets/install_banner/install_banner_view.dart';
import 'package:boogieplayer/shared/widgets/toast/toast_layer_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      observers: [RiverpodObserver()],
      child: TranslationProvider(
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: getAppThemeData(mode: ThemeMode.dark, appColors: darkColors),
          routerConfig: router,
          builder: (_, child) => SquareColumn(
            child: AppStartupWidget(
              onLoaded: (_) => InstallBannerView(
                child: Stack(
                  fit: StackFit.expand,
                  children: [child!, const ToastLayerView()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// On web, caps the app width to its height, so a landscape browser window
/// renders the app as a centered square with side margins painted in the app
/// background color. A portrait window, like any phone, keeps its full width.
class SquareColumn extends StatelessWidget {
  const SquareColumn({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return child;
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final width = height;
        if (!height.isFinite || constraints.maxWidth <= width) {
          return child;
        }
        return ColoredBox(
          color: ThemeColors.background(context),
          child: Center(
            child: SizedBox(
              width: width,
              height: height,
              // AppText scales with the MediaQuery width. Reporting the
              // square width would blow text up, so report a phone's width
              // for this height: text keeps its phone size, the layout still
              // gets the whole square through its constraints.
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  size: Size(height * AppConstants.portraitAspectRatio, height),
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
