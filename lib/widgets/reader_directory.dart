import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';

Future<void> showReaderDirectory(
  BuildContext context, {
  required int count,
  required int current,
  required String Function(int) title,
  required String? Function(int) subtitle,
  required ValueChanged<int> onSelect,
}) async {
  if (count == 0) return;
  final selected = await host.showModalBottomSheet<int>(
    context: context,
    routeSettings: const RouteSettings(name: '/modalBottomSheet'),
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => host.Theme(
      data: AppStyle.darkTheme,
      child: MaterialRegion(
        child: Builder(builder: (context) {
          final theme = Theme.of(context);
          final colors = theme.colorScheme;
          return FractionallySizedBox(
            heightFactor: .8,
            child: Material(
              color: colors.surfaceContainerLow,
              child: SafeArea(
                  top: false,
                  child: Column(children: [
                    const SizedBox(height: 12),
                    Container(
                        width: 32,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        )),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 12, 8),
                      child: Row(children: [
                        Expanded(
                            child: Text('目录'.i18n,
                                style: theme.textTheme.titleLarge)),
                        Text('${current + 1} / $count',
                            style: theme.textTheme.labelLarge
                                ?.copyWith(color: colors.onSurfaceVariant)),
                        const SizedBox(width: 8),
                        IconButton(
                            tooltip: '关闭'.i18n,
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded)),
                      ]),
                    ),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    Expanded(
                        child: ScrollablePositionedList.builder(
                      initialScrollIndex: current,
                      itemCount: count,
                      padding: const EdgeInsets.all(12),
                      itemBuilder: (context, i) {
                        final description = subtitle(i);
                        final active = i == current;
                        return ListTile(
                          selected: active,
                          selectedColor: colors.onSecondaryContainer,
                          selectedTileColor: colors.secondaryContainer,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18)),
                          title: Text(title(i),
                              maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: description == null || description.isEmpty
                              ? null
                              : Text(description,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: active
                              ? const Icon(Icons.menu_book_rounded)
                              : null,
                          onTap: () => Navigator.pop(context, i),
                        );
                      },
                    )),
                  ])),
            ),
          );
        }),
      ),
    ),
  );
  if (selected != null && context.mounted) onSelect(selected);
}
