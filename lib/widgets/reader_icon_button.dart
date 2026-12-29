import 'package:material_ui/material_ui.dart';

/// Keep the full cell interactive and the state layer centered on its icon.
class ReaderIconButton extends StatelessWidget {
  const ReaderIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final Widget icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onPressed,
        radius: 20,
        child: SizedBox(height: 48, child: Center(child: icon)),
      ),
    );
  }
}
