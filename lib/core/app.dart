import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:boogieplayer/core/riverpod/riverpod_observers.dart';
import 'package:boogieplayer/core/routing/router.dart';
import 'package:boogieplayer/core/startup/app_startup_widget.dart';
import 'package:boogieplayer/core/theme/app_colors.dart';
import 'package:boogieplayer/shared/constants/app_constants.dart';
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
          builder: (_, child) => PortraitColumn(
            child: AppStartupWidget(
              onLoaded: (_) => Stack(
                fit: StackFit.expand,
                children: [child!, const ToastLayerView()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// On web, caps the app width to a portrait aspect ratio, so a landscape
/// browser window renders the app as a centered column with side margins
/// painted in the app background color.
class PortraitColumn extends StatelessWidget {
  const PortraitColumn({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return child;
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final width = height * AppConstants.portraitAspectRatio;
        if (!height.isFinite || constraints.maxWidth <= width) {
          return child;
        }
        return ColoredBox(
          color: ThemeColors.background(context),
          child: Center(
            child: SizedBox(
              width: width,
              height: height,
              // AppText scales with MediaQuery width: report the column size.
              child: MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(size: Size(width, height)),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
