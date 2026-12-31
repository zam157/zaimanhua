import 'package:material_ui/material_ui.dart';

/// One transition for both navigators. The nested root must not paint a
/// background while a detail page slides over the library.
class AppRoute<T> extends MaterialPageRoute<T> {
  AppRoute({
    required Widget Function() page,
    super.settings,
    bool instant = false,
  }) : _duration = instant || reduceMotion
           ? Duration.zero
           : const Duration(milliseconds: 360),
       super(builder: (_) => page());

  static bool reduceMotion = false;
  final Duration _duration;

  @override
  Duration get transitionDuration => _duration;
  @override
  Duration get reverseTransitionDuration => _duration;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_duration == Duration.zero) return child;
    return const PageTransitionsTheme().builders[TargetPlatform.iOS]!
        .buildTransitions<T>(
          this,
          context,
          animation,
          secondaryAnimation,
          child,
        );
  }
}
