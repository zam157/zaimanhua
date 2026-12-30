import 'package:zai_x/routes/predictive_back.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/services/search_history_service.dart';

/// 搜索框下方的历史与本地建议
///
/// 官方热门搜索接口已失效，这里改用本机资料：搜过的词、看过与收藏的作品。
/// AI 模式下改显示示例描述与 AI 搜索历史。
class SearchSuggestionView extends StatelessWidget {
  const SearchSuggestionView({
    required this.history,
    required this.suggestions,
    required this.onSearch,
    required this.onRemoveHistory,
    required this.onClearHistory,
    required this.onOpen,
    this.aiMode = false,
    this.dismissMatches,
    this.examples = const [],
    super.key,
  });

  final List<String> history;
  final List<LocalSearchSuggestion> suggestions;
  final void Function(String keyword) onSearch;
  final void Function(String keyword) onRemoveHistory;
  final void Function() onClearHistory;
  final void Function(int id) onOpen;

  /// AI 模式：显示示例描述与 AI 搜索历史
  final bool aiMode;
  final VoidCallback? dismissMatches;

  /// AI 模式的示例描述（简体原文，显示时转换）
  final List<String> examples;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final related = aiMode || suggestions.isNotEmpty;
    final content = Material(
        color: aiMode ? colors.tertiaryContainer : colors.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(children: [
                Icon(aiMode ? Icons.auto_awesome : Icons.bookmarks_outlined,
                    color:
                        aiMode ? colors.onTertiaryContainer : colors.primary),
                const SizedBox(width: 10),
                Expanded(
                    child: Text((aiMode ? '用一句话描述想看的作品' : '本机相关').i18n,
                        style: theme.textTheme.titleMedium)),
              ])),
          if (aiMode) ...[
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('AI 会依标题、题材与简介帮你挑选'.i18n,
                    style: theme.textTheme.bodySmall)),
            const SizedBox(height: 8),
            for (final example in examples)
              ListTile(
                  title: Text(example.i18n),
                  trailing: const Icon(Icons.north_west_rounded, size: 18),
                  onTap: () => onSearch(example.i18n)),
          ] else
            for (final item in suggestions)
              ListTile(
                  title: Text(item.title.i18n,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(item.from.i18n),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onOpen(item.id)),
          const SizedBox(height: 8),
        ]));
    final matches = dismissMatches == null
        ? content
        : PredictiveBackScope(
            enabled: suggestions.isNotEmpty,
            onBack: dismissMatches!,
            builder: (context, progress, child) => ClipRect(
                child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 1 - progress,
              child: Opacity(opacity: 1 - progress, child: child),
            )),
            child: content,
          );
    final recent =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Text((aiMode ? 'AI 搜索历史' : '搜索历史').i18n,
                style: theme.textTheme.titleMedium)),
        if (history.isNotEmpty)
          TextButton.icon(
              icon: const Icon(Icons.delete_outline, size: 18),
              onPressed: onClearHistory,
              label: Text('清除'.i18n)),
      ]),
      if (history.isEmpty)
        Center(
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Column(children: [
                  CircleAvatar(
                      radius: 32,
                      backgroundColor: colors.secondaryContainer,
                      child: Icon(Icons.history_rounded,
                          size: 32, color: colors.onSecondaryContainer)),
                  const SizedBox(height: 16),
                  Text((aiMode ? '还没有 AI 搜索记录' : '还没有搜索记录').i18n,
                      style: theme.textTheme.bodyLarge),
                ])))
      else
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final word in history)
            InputChip(
                backgroundColor: colors.surfaceContainerHigh,
                side: BorderSide.none,
                shape: const StadiumBorder(),
                label: Text(word.i18n,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                onPressed: () => onSearch(word),
                onDeleted: () => onRemoveHistory(word),
                deleteIcon: const Icon(Icons.close, size: 16)),
        ]),
    ]);
    return LayoutBuilder(builder: (context, box) {
      final split = related && box.maxWidth >= 840;
      final inset = split
          ? 24.0
          : ((box.maxWidth - 768) / 2).clamp(16.0, double.infinity);
      return ListView(
          padding: EdgeInsets.fromLTRB(inset, 12, inset, 32),
          children: [
            if (split)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: matches),
                const SizedBox(width: 24),
                Expanded(child: recent)
              ])
            else ...[
              if (related) ...[matches, const SizedBox(height: 20)],
              recent
            ],
          ]);
    });
  }
}
