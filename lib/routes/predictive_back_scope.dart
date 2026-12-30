part of 'predictive_back.dart';

/// TabBarView keeps offscreen tabs alive. Only the selected tab may intercept back.
class BackTab extends StatelessWidget {
  const BackTab(
      {super.key,
      required this.controller,
      required this.index,
      required this.child});
  final TabController controller;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        child: child,
        builder: (_, child) =>
            _BackEnabled(enabled: controller.index == index, child: child!),
      );
}

class _BackEnabled extends InheritedWidget {
  const _BackEnabled({required this.enabled, required super.child});
  final bool enabled;
  @override
  bool updateShouldNotify(_BackEnabled oldWidget) =>
      enabled != oldWidget.enabled;
}

/// A transient layer inside a page. Only the last enabled layer on the
/// current route receives back. Never change business state during a drag.
class PredictiveBackScope extends StatefulWidget {
  const PredictiveBackScope({
    super.key,
    this.enabled = true,
    required this.onBack,
    required this.child,
    this.builder,
  });

  final bool enabled;
  final VoidCallback onBack;
  final Widget child;
  final Widget Function(BuildContext, double progress, Widget child)? builder;

  @override
  State<PredictiveBackScope> createState() => _PredictiveBackScopeState();
}

class _PredictiveBackScopeState extends State<PredictiveBackScope>
    with SingleTickerProviderStateMixin {
  static final _layers = Expando<List<_PredictiveBackScopeState>>();
  static _PredictiveBackScopeState? top(ModalRoute<dynamic> route) =>
      _layers[route]?.lastOrNull;

  ModalRoute<dynamic>? _route;
  late final _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );

  void _register() {
    final active =
        context.dependOnInheritedWidgetOfExactType<_BackEnabled>()?.enabled ??
            true;
    final route = widget.enabled && active ? ModalRoute.of(context) : null;
    if (route == _route) return;
    if (_route != null) _layers[_route!]?.remove(this);
    _route = route;
    _progress.reset();
    if (route != null) (_layers[route] ??= []).add(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _register();
  }

  @override
  void didUpdateWidget(PredictiveBackScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled != oldWidget.enabled) _register();
  }

  @override
  void dispose() {
    if (_route != null) _layers[_route!]?.remove(this);
    _progress.dispose();
    super.dispose();
  }

  void drag(double value) {
    if (mounted && _route != null) _progress.value = value;
  }

  void cancel() {
    if (mounted) _progress.animateBack(0, curve: Curves.easeOutCubic);
  }

  void commit() {
    if (!mounted || _route == null) return;
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _route == null,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && _route != null && top(_route!) == this) commit();
        },
        child: AnimatedBuilder(
          animation: _progress,
          child: widget.child,
          builder: (context, child) {
            final value = _progress.value;
            return widget.builder?.call(context, value, child!) ??
                Opacity(opacity: 1 - value, child: child);
          },
        ),
      );
}
