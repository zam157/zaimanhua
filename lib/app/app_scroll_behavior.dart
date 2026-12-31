import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Shared by the host app and material_ui content, including modal routes.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior({this.bounce = true});

  final bool bounce;

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    // Keep native desktop scrolling, iOS momentum and horizontal page snapping.
    final scrollable = context.widget;
    if (getPlatform(context) == TargetPlatform.android &&
        bounce &&
        !MediaQuery.disableAnimationsOf(context) &&
        scrollable is Scrollable &&
        scrollable.axis == Axis.vertical) {
      return const BouncingScrollPhysics(
          parent: RangeMaintainingScrollPhysics());
    }
    return super.getScrollPhysics(context);
  }

  @override
  bool shouldNotify(covariant AppScrollBehavior oldDelegate) =>
      bounce != oldDelegate.bounce;
}
