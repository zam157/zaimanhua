import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/material_region.dart';

class PageAppBar extends StatelessWidget implements PreferredSizeWidget {
  static const toolbarHeight = 64.0;
  static double inset(double width) => width >= 600 ? 28 : 20;

  final String title;
  final bool automaticallyImplyLeading;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;

  const PageAppBar({
    super.key,
    required this.title,
    this.automaticallyImplyLeading = true,
    this.actions = const [],
    this.bottom,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(toolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    return MaterialRegion(
      child: LayoutBuilder(builder: (context, constraints) {
        return modern.AppBar(
          automaticallyImplyLeading: automaticallyImplyLeading,
          centerTitle: false,
          titleSpacing: inset(constraints.maxWidth),
          toolbarHeight: toolbarHeight,
          backgroundColor: background,
          scrolledUnderElevation: 0,
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions:
              actions.isEmpty ? null : [...actions, const SizedBox(width: 8)],
          bottom: bottom,
        );
      }),
    );
  }
}
