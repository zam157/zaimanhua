import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/models/comic/view_point_model.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_x/widgets/app_refresh.dart';
import 'package:zai_x/widgets/status/app_empty_widget.dart';
import 'package:zai_x/widgets/status/app_loadding_widget.dart';

Future<void> showReaderViewPoints(
  BuildContext context,
  ComicReaderController reader,
) => showModalBottomSheet<void>(
  context: context,
  routeSettings: const RouteSettings(name: '/modalBottomSheet'),
  isScrollControlled: true,
  useSafeArea: true,
  constraints: const BoxConstraints(maxWidth: 640),
  clipBehavior: Clip.antiAlias,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (_) =>
      MaterialRegion(transparent: true, child: _ViewPointSheet(reader)),
);

class _Heading extends StatelessWidget {
  const _Heading(this.count);
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('吐槽'.i18n, style: theme.textTheme.titleLarge),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            '$count',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _Bubbles extends StatelessWidget {
  const _Bubbles(this.items);
  final Iterable<ComicViewPointModel> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in items)
          Container(
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              item.content.i18n,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSecondaryContainer,
              ),
            ),
          ),
      ],
    );
  }
}

class _ViewPointSheet extends StatefulWidget {
  const _ViewPointSheet(this.reader);
  final ComicReaderController reader;

  @override
  State<_ViewPointSheet> createState() => _ViewPointSheetState();
}

class _ViewPointSheetState extends State<_ViewPointSheet> {
  final _text = TextEditingController();
  bool _sending = false;
  ComicReaderController get reader => widget.reader;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final content = _text.text.trim();
    if (_sending || content.isEmpty) return;
    final route = ModalRoute.of(context);
    setState(() => _sending = true);
    try {
      final sent = await reader.sendViewPoint(content);
      if (mounted && sent && route?.isCurrent == true) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Material(
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, box) {
              final compact = box.maxHeight < 220;
              return SizedBox(
                height:
                    box.maxHeight *
                    (keyboard > 0 || box.maxHeight < 500 ? 1 : .84),
                child: Column(
                  children: [
                    if (!compact) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: 32,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 6, 12, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: SignalBuilder(
                                builder: (_) =>
                                    _Heading(reader.viewPoints.length),
                              ),
                            ),
                            _closeButton(),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                    ],
                    Expanded(
                      child: AppRefresh(
                        onRefresh: reader.loadViewPoints,
                        child: SignalBuilder(builder: (_) => _list()),
                      ),
                    ),
                    Material(
                      color: colors.surfaceContainer,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 4 : 12,
                          vertical: compact ? 2 : 12,
                        ),
                        child: Row(
                          children: [
                            if (compact) _closeButton(),
                            Expanded(
                              child: TextField(
                                controller: _text,
                                readOnly: _sending,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _send(),
                                decoration: InputDecoration(
                                  hintText: '发表吐槽'.i18n,
                                  hintMaxLines: 1,
                                  isDense: true,
                                  filled: true,
                                  fillColor: colors.surfaceContainerHighest,
                                  border: const OutlineInputBorder(
                                    borderSide: BorderSide.none,
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(28),
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ValueListenableBuilder(
                              valueListenable: _text,
                              builder: (_, value, child) => IconButton.filled(
                                tooltip: '发布'.i18n,
                                onPressed: _sending || value.text.trim().isEmpty
                                    ? null
                                    : _send,
                                icon: _sending
                                    ? const SizedBox.square(
                                        dimension: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.send_rounded),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _closeButton() => IconButton(
    tooltip: '关闭'.i18n,
    onPressed: () => Navigator.pop(context),
    icon: const Icon(Icons.close_rounded),
  );

  Widget _list() {
    final items = reader.viewPoints.toList();
    if (items.isEmpty) {
      if (reader.viewPointsLoading.value) return const AppLoaddingWidget();
      return AppEmptyWidget(
        title: reader.viewPointsFailed.value ? '加载失败，请重试'.i18n : '暂无吐槽'.i18n,
        icon: Icons.forum_outlined,
        onRefresh: reader.loadViewPoints,
      );
    }
    if (reader.settings.comicReaderOldViewPoint.value) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _Bubbles(items),
      );
    }
    final theme = Theme.of(context);
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, index) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(item.content.i18n, style: theme.textTheme.bodyLarge),
        );
      },
    );
  }
}
