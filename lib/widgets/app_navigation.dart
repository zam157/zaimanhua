import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';

class AppNavigation extends StatelessWidget {
  const AppNavigation(
      {super.key,
      required this.wide,
      required this.order,
      required this.current,
      required this.onSelected});
  final bool wide;
  final List<int> order;
  final int current;
  final ValueChanged<int> onSelected;

  static const _labels = ['漫画', '资讯', '轻小说', '浏览记录', '我的', '画廊'];
  static const _icons = [
    Remix.book_2_line,
    Remix.article_line,
    Remix.book_open_line,
    Icons.history_outlined,
    Remix.user_smile_line,
    Icons.auto_stories_outlined,
  ];
  static const _activeIcons = [
    Remix.book_2_fill,
    Remix.article_fill,
    Remix.book_open_fill,
    Icons.history_rounded,
    Remix.user_smile_fill,
    Icons.auto_stories,
  ];

  @override
  Widget build(BuildContext context) {
    final selected = order.indexOf(current);
    void select(int position) => onSelected(order[position]);
    return MaterialRegion(
        child: wide
            ? NavigationRail(
                minWidth: 84,
                scrollable: true,
                useIndicator: true,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: select,
                selectedIndex: selected,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset('assets/images/zaimanhua_x.png',
                        width: 40, height: 40),
                  ),
                ),
                selectedLabelTextStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                unselectedLabelTextStyle: const TextStyle(fontSize: 12),
                destinations: [
                  for (final i in order)
                    NavigationRailDestination(
                      icon: Icon(_icons[i]),
                      selectedIcon: Icon(_activeIcons[i]),
                      label: Text(_labels[i].i18n),
                    ),
                ],
              )
            : NavigationBar(
                height: 68,
                elevation: 0,
                selectedIndex: selected,
                onDestinationSelected: select,
                destinations: [
                  for (final i in order)
                    NavigationDestination(
                        icon: Icon(_icons[i]),
                        selectedIcon: Icon(_activeIcons[i]),
                        label: _labels[i].i18n),
                ],
              ));
  }
}
