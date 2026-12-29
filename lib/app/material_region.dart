import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_style.dart';

/// Scope the new component library without replacing GetMaterialApp or its
/// navigator. Routes opened by the region use the delegate on the root app.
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

  static final _light = _theme(Brightness.light);
  static final _dark = _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xff1374d4),
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: colors,
      fontFamily: AppStyle.appFontFamily,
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
    final host = legacy.Theme.of(context);
    return Theme(
      data: (brightness ?? host.brightness) == Brightness.dark ? _dark : _light,
      child: transparent
          ? Material(type: MaterialType.transparency, child: child)
          : Material(color: host.scaffoldBackgroundColor, child: child),
    );
  }
}
