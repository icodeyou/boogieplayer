import 'package:boogieplayer/core/app.dart';
import 'package:boogieplayer/core/audio/tempo_audio_platform.dart';
import 'package:boogieplayer/core/i18n/translations.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  registerTempoAudioPlatform();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await LocaleSettings.useDeviceLocale();
  runApp(const MyApp());
}
