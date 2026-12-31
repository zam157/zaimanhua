import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/page_app_bar.dart';

class CategoryBrowser extends StatelessWidget {
  const CategoryBrowser({
    super.key,
    required this.title,
    required this.filters,
    required this.child,
  });
  final String Function() title;
  final List<Widget> Function() filters;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PreferredSize(
      preferredSize: const Size.fromHeight(PageAppBar.toolbarHeight),
      child: SignalBuilder(
        builder: (_) => PageAppBar(
          title: title(),
          actions: [
            Builder(
              builder: (context) => IconButton(
                tooltip: '筛选'.i18n,
                icon: const Icon(Icons.filter_list_rounded),
                onPressed: () => Scaffold.of(context).openEndDrawer(),
              ),
            ),
          ],
        ),
      ),
    ),
    endDrawer: MaterialRegion(
      transparent: true,
      child: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              ListTile(
                title: Text('筛选'.i18n),
                trailing: Builder(
                  builder: (context) => IconButton(
                    tooltip: '关闭'.i18n,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
              Expanded(
                child: SignalBuilder(
                  builder: (_) => ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    children: filters(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    body: MaterialRegion(child: child),
  );
}

class CategoryChoices extends StatelessWidget {
  const CategoryChoices({
    super.key,
    required this.title,
    required this.choices,
    required this.value,
    required this.select,
  });
  final String title;
  final Map<int, String> choices;
  final int value;
  final ValueChanged<int> select;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 16),
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        children: [
          for (final entry in choices.entries)
            ChoiceChip(
              label: Text(entry.value),
              selected: entry.key == value,
              onSelected: (_) {
                Navigator.pop(context);
                if (entry.key != value) select(entry.key);
              },
            ),
        ],
      ),
      const SizedBox(height: 10),
      const Divider(height: 1),
    ],
  );
}
