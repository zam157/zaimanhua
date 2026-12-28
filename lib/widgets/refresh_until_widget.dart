import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';

/// 一个加载图标会旋转的加载按钮。加载图标（[Remix.refresh_line]）在左，文字（[text])在
/// 右。
///
/// 在点击widget时会在执行[onRefresh]函数的同时旋转加载图标。加载图标会一直旋转直到该函数
/// 返还。
///
/// 加载图标会旋转不小于1秒的时间，即如果[onRefresh]函数在1秒之内执行完毕，加载图标会继续旋
/// 转直到距离onRefresh函数开始执行已经过了1秒。
class RefreshUntilWidget extends StatefulWidget {
  final Future Function() onRefresh;
  final String text;

  const RefreshUntilWidget({
    super.key,
    required this.onRefresh,
    required this.text,
  });

  @override
  State<RefreshUntilWidget> createState() => _RefreshUntilWidgetState();
}

class _RefreshUntilWidgetState extends State<RefreshUntilWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(seconds: 1),
    vsync: this,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_controller.isAnimating) return;
    setState(() {
      _controller.repeat();
    });
    try {
      await Future.wait(
          [widget.onRefresh(), Future.delayed(const Duration(seconds: 1))]);
    } finally {
      if (mounted) {
        setState(() {
          _controller.reset();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
      onPressed: _controller.isAnimating ? null : _refresh,
      icon: RotationTransition(
          turns: _controller, child: const Icon(Remix.refresh_line, size: 18)),
      label: Text(widget.text));
}
