import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/material_region.dart';

class TabAppBar extends StatelessWidget implements PreferredSizeWidget {
  final List<Tab> tabs;
  final TabController? controller;
  final String? searchLabel;
  final VoidCallback? onSearch;

  const TabAppBar(
      {required this.tabs,
      this.controller,
      this.searchLabel,
      this.onSearch,
      super.key})
      : assert((searchLabel == null) == (onSearch == null));

  @override
  Widget build(BuildContext context) {
    return MaterialRegion(
        child: SafeArea(
            bottom: false,
            child: LayoutBuilder(builder: (context, constraints) {
              final colors = modern.Theme.of(context).colorScheme;
              final wide = constraints.maxWidth >= 600;
              return Padding(
                  padding: EdgeInsets.symmetric(horizontal: wide ? 12 : 4),
                  child: Row(children: [
                    Expanded(
                        child: TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      controller: controller,
                      labelColor: colors.primary,
                      unselectedLabelColor: colors.onSurfaceVariant,
                      labelStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                      labelPadding:
                          EdgeInsets.symmetric(horizontal: wide ? 18 : 10),
                      indicator: UnderlineTabIndicator(
                          borderSide:
                              BorderSide(width: 3, color: colors.primary),
                          borderRadius: BorderRadius.circular(3)),
                      indicatorSize: TabBarIndicatorSize.label,
                      dividerColor: Colors.transparent,
                      tabs: tabs,
                    )),
                    if (onSearch != null)
                      if (wide)
                        modern.FilledButton.tonalIcon(
                            onPressed: onSearch,
                            icon: const Icon(Icons.search),
                            label: Text(searchLabel!),
                            style: modern.FilledButton.styleFrom(
                                minimumSize: const Size(152, 44)))
                      else
                        modern.IconButton(
                            onPressed: onSearch,
                            tooltip: searchLabel,
                            icon: const Icon(Icons.search)),
                  ]));
            })));
  }

  @override
  Size get preferredSize => const Size.fromHeight(56);
}
