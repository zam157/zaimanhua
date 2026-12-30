import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:zai_x/modules/index/index_controller.dart';
import 'package:zai_x/routes/predictive_back.dart';

/// Let focused controls handle their keys before falling back to navigation.
class KeyboardBack extends StatelessWidget {
  const KeyboardBack({super.key, required this.root, required this.child});

  final BackRouteObserver root;
  final Widget child;

  static const _keys = [
    SingleActivator(LogicalKeyboardKey.escape),
    SingleActivator(LogicalKeyboardKey.backspace),
    SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true),
    SingleActivator(LogicalKeyboardKey.browserBack),
    SingleActivator(LogicalKeyboardKey.goBack),
  ];

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (!_keys.any((key) => key.accepts(event, HardwareKeyboard.instance))) {
      return KeyEventResult.ignored;
    }
    final focus = FocusManager.instance.primaryFocus;
    final editor =
        focus?.context?.findAncestorWidgetOfExactType<EditableText>();
    if (editor != null) {
      if (event.logicalKey == LogicalKeyboardKey.backspace ||
          event.logicalKey == LogicalKeyboardKey.arrowLeft ||
          !editor.controller.value.composing.isCollapsed) {
        return KeyEventResult.ignored;
      }
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        if (event is KeyDownEvent) focus?.unfocus();
        return KeyEventResult.handled;
      }
    }

    // A held key must not walk back through the whole stack.
    if (event is! KeyDownEvent || SmartDialog.checkExist()) {
      return KeyEventResult.handled;
    }
    final main = root.top;
    if (main == null || !main.isCurrent) return KeyEventResult.ignored;
    final route = main.isFirst && Get.isRegistered<IndexController>()
        ? Get.find<IndexController>().contentRoute
        : main;
    if (route == null || !route.isCurrent || route.isFirst) {
      // Leave system back at the application root to the platform.
      return KeyEventResult.ignored;
    }
    if (route is PopupRoute && !route.barrierDismissible) {
      return KeyEventResult.handled;
    }
    final navigator = route.navigator;
    if (navigator != null && !navigator.userGestureInProgress) {
      navigator.maybePop();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        onKeyEvent: _handleKey,
        child: child,
      );
}
