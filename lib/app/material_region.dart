import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';

/// Provide material_ui defaults above the navigator without changing GetX's
/// Flutter Material theme or adding a painted surface around the app.
class MaterialUiTheme extends StatelessWidget {
  const MaterialUiTheme({super.key, required this.child, this.brightness});

  final Brightness? brightness;
  final Widget child;

  static final _light = _theme(Brightness.light);
  static final _dark = _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    const expressive = StyleVariant.material3Expressive;
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xff1374d4),
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: AppStyle.appFontFamily,
      filledButtonTheme: const FilledButtonThemeData(variant: expressive),
      elevatedButtonTheme: const ElevatedButtonThemeData(variant: expressive),
      outlinedButtonTheme: const OutlinedButtonThemeData(variant: expressive),
      textButtonTheme: const TextButtonThemeData(variant: expressive),
      iconButtonTheme: const IconButtonThemeData(variant: expressive),
      floatingActionButtonTheme:
          const FloatingActionButtonThemeData(variant: expressive),
      sliderTheme: const SliderThemeData(
        // material_ui 1.14 still defaults to the legacy tracks.
        // ignore: deprecated_member_use
        year2023: false,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        // ignore: deprecated_member_use
        year2023: false,
      ),
      textTheme: const TextTheme(
        titleMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        bodySmall: TextStyle(fontSize: 12),
      ),
      tooltipTheme:
          const TooltipThemeData(waitDuration: Duration(milliseconds: 500)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mode = brightness ?? legacy.Theme.of(context).brightness;
    return Theme(
      data: mode == Brightness.dark ? _dark : _light,
      child: child,
    );
  }
}

class MaterialRegion extends StatelessWidget {
  const MaterialRegion(
      {super.key,
      required this.child,
      this.transparent = false,
      this.brightness});

  /// Reader content uses a dark host even when the app is in light mode.
  final Brightness? brightness;
  final bool transparent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final host = legacy.Theme.of(context);
    return MaterialUiTheme(
      brightness: brightness,
      child: transparent
          ? Material(type: MaterialType.transparency, child: child)
          : Material(color: host.scaffoldBackgroundColor, child: child),
    );
  }
}
