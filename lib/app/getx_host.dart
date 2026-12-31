// GetMaterialApp 4.x requires Flutter's own ThemeData and localization types.
// Keep this boundary separate from the material_ui widgets rendered below it.
import 'package:flutter/material.dart' as host;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:material_ui/material_ui.dart' as ui;

abstract final class GetxHost {
  static final light = host.ThemeData.light().copyWith(
    scaffoldBackgroundColor: host.Colors.white,
  );
  static final dark = host.ThemeData.dark().copyWith(
    scaffoldBackgroundColor: host.Colors.black,
  );
  static const darkMode = host.ThemeMode.dark;
  static const lightMode = host.ThemeMode.light;
  static const modes = host.ThemeMode.values;
  static const delegates = [
    ui.GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  static host.Brightness brightness(host.BuildContext context) =>
      host.Theme.of(context).brightness;
}
