import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/material_region.dart';

class TabAppBar extends StatelessWidget implements PreferredSizeWidget {
  static const _toolbarHeight = 64.0;
  static const _tabHeight = 56.0;
  static const _contentGap = 12.0;

  final String title;
  final List<String> tabs;
  final TabController? controller;
  final String? searchLabel;
  final VoidCallback? onSearch;
  final List<Widget> actions;

  const TabAppBar({
    super.key,
    required this.title,
    required this.tabs,
    this.controller,
    this.searchLabel,
    this.onSearch,
    this.actions = const [],
  }) : assert((searchLabel == null) == (onSearch == null));

  @override
  Size get preferredSize =>
      const Size.fromHeight(_toolbarHeight + _tabHeight + _contentGap);

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    return MaterialRegion(
      child: LayoutBuilder(builder: (context, constraints) {
        final colors = modern.Theme.of(context).colorScheme;
        final wide = constraints.maxWidth >= 600;
        final inset = wide ? 28.0 : 20.0;
        return modern.AppBar(
          automaticallyImplyLeading: false,
          centerTitle: false,
          titleSpacing: inset,
          toolbarHeight: _toolbarHeight,
          backgroundColor: background,
          scrolledUnderElevation: 0,
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            if (onSearch != null)
              if (wide)
                modern.FilledButton.tonalIcon(
                  onPressed: onSearch,
                  icon: const Icon(Icons.search),
                  label: Text(searchLabel!),
                )
              else
                modern.IconButton(
                  onPressed: onSearch,
                  tooltip: searchLabel,
                  icon: const Icon(Icons.search),
                ),
            ...actions,
            const SizedBox(width: 8),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(_tabHeight + _contentGap),
            child: Padding(
              padding: const EdgeInsets.only(bottom: _contentGap),
              child: SizedBox(
                height: _tabHeight,
                width: double.infinity,
                child: TabBar(
                  controller: controller,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: colors.primary,
                  unselectedLabelColor: colors.onSurfaceVariant,
                  labelStyle: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                  labelPadding: EdgeInsets.symmetric(horizontal: inset),
                  indicator: UnderlineTabIndicator(
                    borderSide: BorderSide(width: 3, color: colors.primary),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  indicatorSize: TabBarIndicatorSize.label,
                  dividerColor: colors.outlineVariant,
                  dividerHeight: 1,
                  tabs: [
                    for (final text in tabs) Tab(text: text, height: _tabHeight)
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
