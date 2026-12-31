import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:zai_x/modules/index/index_controller.dart';
import 'package:zai_x/routes/predictive_back.dart';

/// Bind side buttons to the reader's route, independent of keyboard focus.
/// An open dialog or a page pushed above it must never turn the page behind it.
class ReaderMouseButtons extends StatefulWidget {
  const ReaderMouseButtons(
      {super.key, required this.turnPage, required this.child});

  final ValueChanged<LogicalKeyboardKey> turnPage;
  final Widget child;
  static final _readers = Expando<_ReaderMouseButtonsState>();

  @override
  State<ReaderMouseButtons> createState() => _ReaderMouseButtonsState();
}

class _ReaderMouseButtonsState extends State<ReaderMouseButtons> {
  ModalRoute<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route == _route) return;
    if (_route != null) ReaderMouseButtons._readers[_route!] = null;
    _route = route;
    if (route != null) ReaderMouseButtons._readers[route] = this;
  }

  @override
  void dispose() {
    if (_route != null) ReaderMouseButtons._readers[_route!] = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// Modal barriers accept any mouse button. Claim side presses before the
// barrier can also dismiss a dialog on pointer up.
class _SideButtonRecognizer extends EagerGestureRecognizer {
  _SideButtonRecognizer()
      : super(
          supportedDevices: const {PointerDeviceKind.mouse},
          allowedButtonsFilter: (buttons) =>
              buttons == kBackMouseButton || buttons == kForwardMouseButton,
        );

  late ValueChanged<int> onPress;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    onPress(event.buttons);
  }
}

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
    return _navigate();
  }

  KeyEventResult _navigate({int? mouseButton}) {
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
    if (navigator == null || navigator.userGestureInProgress) {
      return KeyEventResult.handled;
    }
    if (mouseButton != null) {
      final reader = ReaderMouseButtons._readers[route];
      if (reader != null) {
        reader.widget.turnPage(mouseButton == kBackMouseButton
            ? LogicalKeyboardKey.pageUp
            : LogicalKeyboardKey.pageDown);
        return KeyEventResult.handled;
      }
      if (mouseButton == kForwardMouseButton) return KeyEventResult.ignored;
    }
    navigator.maybePop();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        onKeyEvent: _handleKey,
        child: RawGestureDetector(
          gestures: {
            _SideButtonRecognizer:
                GestureRecognizerFactoryWithHandlers<_SideButtonRecognizer>(
              _SideButtonRecognizer.new,
              (recognizer) {
                recognizer.onPress = (button) {
                  if (!SmartDialog.checkExist()) _navigate(mouseButton: button);
                };
              },
            ),
          },
          child: child,
        ),
      );
}
