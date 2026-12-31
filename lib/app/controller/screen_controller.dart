import 'package:flutter/widgets.dart';

/// Controllers belong to one mounted screen. A parent can also supply a
/// controller it owns (for example, a tab that must retain its scroll position).
abstract class ScreenController {
  bool _closed = false;
  bool get isClosed => _closed;

  void onInit() {}
  void onReady() {}
  void onClose() {}

  void dispose() {
    if (_closed) return;
    _closed = true;
    onClose();
  }
}

abstract class TabScreenController extends ScreenController {
  late final TickerProvider vsync;
}

/// Keeps the reader controller alive until the route finishes sliding out.
class ReaderSession<T extends ScreenController> extends ControllerScreen<T> {
  const ReaderSession({required this.create, required this.builder, super.key});
  final T Function() create;
  final Widget Function(T) builder;

  @override
  State<ReaderSession<T>> createState() => _ReaderSessionState<T>();
}

class _ReaderSessionState<T extends ScreenController>
    extends ScreenState<ReaderSession<T>, T> {
  @override
  T createController() => widget.create();
  @override
  Widget build(BuildContext context) => widget.builder(controller);
}

abstract class ControllerScreen<T extends ScreenController>
    extends StatefulWidget {
  const ControllerScreen({super.key, this.controller});
  final T? controller;
}

abstract class ScreenState<
  W extends ControllerScreen<T>,
  T extends ScreenController
>
    extends State<W>
    with TickerProviderStateMixin {
  late T controller;
  T createController();

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    final value = controller = widget.controller ?? createController();
    if (widget.controller != null) return;
    if (value is TabScreenController) value.vsync = this;
    value.onInit();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(controller, value) && !value.isClosed) {
        value.onReady();
      }
    });
  }

  @override
  void didUpdateWidget(covariant W oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      if (oldWidget.controller == null) controller.dispose();
      _attach();
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }
}
