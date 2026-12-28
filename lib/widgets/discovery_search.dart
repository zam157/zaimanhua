import 'package:flutter/material.dart' as host;
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/widgets/net_image.dart';

class DiscoverySearch extends StatelessWidget {
  const DiscoverySearch(
      {super.key, required this.field, required this.body, this.toggle});
  final Widget field, body;
  final Widget? toggle;

  @override
  Widget build(BuildContext context) {
    return host.Scaffold(
        body: MaterialRegion(
            child: SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: Column(children: [
                      Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                          child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 800),
                              child: field)),
                      if (toggle != null)
                        Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: Align(
                                alignment: Alignment.center, child: toggle)),
                      Expanded(child: body),
                    ]),
                  ),
                ))));
  }
}

class DiscoverySearchBar extends StatefulWidget {
  const DiscoverySearchBar(
      {super.key,
      required this.controller,
      required this.hint,
      required this.onBack,
      required this.onSubmit,
      required this.onChanged});
  final TextEditingController controller;
  final String hint;
  final VoidCallback onBack, onSubmit;
  final ValueChanged<String> onChanged;

  @override
  State<DiscoverySearchBar> createState() => _DiscoverySearchBarState();
}

class _DiscoverySearchBarState extends State<DiscoverySearchBar> {
  final _focus = FocusNode();
  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context);
    return SearchBar(
      controller: widget.controller,
      focusNode: _focus,
      autoFocus: true,
      constraints: const BoxConstraints(minHeight: 52),
      textInputAction: TextInputAction.search,
      hintText: widget.hint,
      elevation: const WidgetStatePropertyAll(0),
      leading: IconButton(
          tooltip: labels.backButtonTooltip,
          onPressed: widget.onBack,
          icon: const Icon(Icons.arrow_back)),
      trailing: [
        ValueListenableBuilder<TextEditingValue>(
            valueListenable: widget.controller,
            builder: (_, value, child) =>
                value.text.isEmpty ? const SizedBox.shrink() : child!,
            child: IconButton(
                tooltip: '清除'.i18n,
                onPressed: () {
                  widget.controller.clear();
                  widget.onChanged('');
                  _focus.requestFocus();
                },
                icon: const Icon(Icons.close))),
        IconButton(
            tooltip: labels.searchFieldLabel,
            onPressed: widget.onSubmit,
            icon: const Icon(Icons.search)),
      ],
      onSubmitted: (_) => widget.onSubmit(),
      onChanged: widget.onChanged,
    );
  }
}

class SearchResultsToggle extends StatelessWidget {
  const SearchResultsToggle({
    super.key,
    required this.expanded,
    required this.count,
    required this.onPressed,
  });

  final bool expanded;
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Center(
          child: FilledButton.tonalIcon(
            onPressed: onPressed,
            icon: AnimatedRotation(
              turns: expanded ? .5 : 0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: const Icon(Icons.expand_more),
            ),
            label: Text(expanded ? "收起".i18n : "展开全部 $count 部".i18n),
          ),
        ),
      );
}

class SearchResultTile extends StatelessWidget {
  const SearchResultTile(
      {super.key,
      required this.title,
      required this.cover,
      required this.author,
      required this.tags,
      required this.chapter,
      this.badge,
      required this.onTap});
  final String? badge;
  final String title, cover, author, tags, chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Card.filled(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        color: badge == null
            ? theme.colorScheme.surfaceContainerLow
            : theme.colorScheme.secondaryContainer,
        child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Stack(children: [
                  NetImage(cover, width: 84, height: 112, borderRadius: 14),
                  if (badge != null)
                    Positioned(
                        bottom: 4,
                        left: 4,
                        right: 4,
                        child: Material(
                            color: theme.colorScheme.secondary,
                            shape: const StadiumBorder(),
                            child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                child: Text(badge!,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                            color: theme
                                                .colorScheme.onSecondary))))),
                ]),
                const SizedBox(width: 16),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(title.i18n,
                          style: theme.textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      for (final line in [author, tags])
                        if (line.isNotEmpty)
                          Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(line.i18n,
                                  style: secondary,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                      if (chapter.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(chapter.i18n,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.primary))),
                    ])),
              ]),
            )));
  }
}
