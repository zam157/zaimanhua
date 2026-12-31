import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/modules/index/index_controller.dart';

part 'predictive_back_scope.dart';

/// A single gesture must never drive both the reader and the detail behind it.
class BackRouteObserver extends NavigatorObserver {
  Route<dynamic>? top;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    top = topRoute;
  }
}

class PredictiveBack extends StatefulWidget {
  const PredictiveBack({super.key, required this.root, required this.child});

  final BackRouteObserver root;
  final Widget child;

  @override
  State<PredictiveBack> createState() => _PredictiveBackState();
}

class _PredictiveBackState extends State<PredictiveBack>
    with WidgetsBindingObserver {
  ModalRoute<dynamic>? _active;
  _PredictiveBackScopeState? _control;
  Route<dynamic>? get _content => Get.isRegistered<IndexController>()
      ? Get.find<IndexController>().contentRoute
      : null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Keep the route alive even if progress reaches 1 before cancel/commit.
  double _value(PredictiveBackEvent event) =>
      (1 - event.progress).clamp(.001, 1.0);

  @override
  bool handleStartBackGesture(PredictiveBackEvent event) {
    if (event.isButtonEvent ||
        _active != null ||
        SmartDialog.checkExist() ||
        Get.defaultTransition != Transition.cupertino ||
        MediaQuery.maybeDisableAnimationsOf(context) == true) {
      return false;
    }
    final root = widget.root.top;
    if (root == null || !root.isCurrent) return false;
    final nested = root.isFirst;
    if (nested && AppNavigator.justClosedMainRoute) return false;
    final route = nested ? _content : root;
    if (route is! ModalRoute ||
        !route.isCurrent ||
        route.navigator!.userGestureInProgress) {
      return false;
    }
    final control = _PredictiveBackScopeState.top(route);
    if (control != null) {
      _control = control;
      _active = route;
      control.drag(event.progress);
      return true;
    }
    if ((route is! GetPageRoute &&
            !(route is PopupRoute && route.barrierDismissible)) ||
        !route.popGestureEnabled) {
      return false;
    }
    _active = route;
    route.handleStartBackGesture(progress: _value(event));
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent event) {
    if (_control != null) {
      _control!.drag(event.progress);
      return;
    }
    _active?.handleUpdateBackGestureProgress(progress: _value(event));
  }

  @override
  void handleCancelBackGesture() {
    final route = _active;
    _active = null;
    final control = _control;
    _control = null;
    if (control != null) {
      control.cancel();
      return;
    }
    route?.handleCancelBackGesture();
  }

  @override
  void handleCommitBackGesture() {
    final route = _active;
    _active = null;
    if (route == null) return;
    final control = _control;
    _control = null;
    final current = route.isCurrent &&
        !SmartDialog.checkExist() &&
        (widget.root.top?.isFirst == true ? _content : widget.root.top) ==
            route;
    if (control != null) {
      if (current && _PredictiveBackScopeState.top(route) == control) {
        control.commit();
      } else {
        control.cancel();
      }
      return;
    }
    final navigator = route.navigator;
    if (navigator == null) return;
    if (!current || route.popDisposition == RoutePopDisposition.doNotPop) {
      route.handleCancelBackGesture();
      return;
    }
    // Flutter's Material commit restarts the animation from 1. Cupertino
    // tracks the finger directly, so continue reversing from its current value.
    navigator.pop();
    route.completed.whenComplete(() {
      if (navigator.mounted) navigator.didStopUserGesture();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
