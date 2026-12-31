import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_color.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/services/reader_font_actions.dart';
import 'package:zai_x/services/novel_font_service.dart';

Widget readingDirection(int value, ValueChanged<int> change) => Padding(
  padding: const EdgeInsets.all(16),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('阅读方向'.i18n),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final option in [
            (ReaderDirection.kLeftToRight, Icons.arrow_forward, '向右'),
            (ReaderDirection.kRightToLeft, Icons.arrow_back, '向左'),
            (ReaderDirection.kUpToDown, Icons.arrow_downward, '向下'),
          ])
            ChoiceChip(
              showCheckmark: false,
              avatar: Icon(option.$2, size: 18),
              label: Text(option.$3.i18n),
              selected: value == option.$1,
              onSelected: (_) => change(option.$1),
            ),
        ],
      ),
    ],
  ),
);

Widget readerStep(
  String title,
  String value,
  VoidCallback? less,
  VoidCallback? more,
) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  child: Row(
    children: [
      Expanded(child: Text(title)),
      IconButton.filledTonal(
        tooltip: '减小'.i18n,
        onPressed: less,
        icon: const Icon(Icons.remove),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(value),
      ),
      IconButton.filledTonal(
        tooltip: '增大'.i18n,
        onPressed: more,
        icon: const Icon(Icons.add),
      ),
    ],
  ),
);

Future<void> showReaderFonts(
  BuildContext context,
  AppSettingsService settings,
) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (sheet) => SafeArea(
      top: false,
      child: SignalBuilder(
        builder: (_) => ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                '选择字体'.i18n,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
            ),
            for (final path in ['', ...settings.novelReaderFontPaths])
              ListTile(
                selected: settings.novelReaderFontPath.value == path,
                leading: Icon(
                  settings.novelReaderFontPath.value == path
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                ),
                title: Text(
                  path.isEmpty
                      ? '系统默认'.i18n
                      : NovelFontService.instance.getFontName(path),
                ),
                trailing: path.isEmpty
                    ? null
                    : IconButton(
                        tooltip: '删除字体'.i18n,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => settings.deleteNovelReaderFont(path),
                      ),
                onTap: () => Navigator.pop(sheet, path),
              ),
            ListTile(
              leading: const Icon(Icons.add),
              title: Text('导入字体'.i18n),
              onTap: () {
                Navigator.pop(sheet);
                settings.pickNovelReaderFont();
              },
            ),
          ],
        ),
      ),
    ),
  );
  if (choice != null) await settings.setNovelReaderFontPath(choice);
}

List<Widget> typographyOptions(AppSettingsService settings) {
  final size = settings.novelReaderFontSize.value;
  final spacing = settings.novelReaderLineSpacing.value;
  return [
    Builder(
      builder: (context) => ListTile(
        title: Text("字体".i18n),
        subtitle: Text(settings.novelReaderFontName),
        onTap: () => showReaderFonts(context, settings),
        trailing: const Icon(Icons.chevron_right),
      ),
    ),
    readerStep(
      '字体大小'.i18n,
      '$size',
      size <= 5 ? null : () => settings.setNovelReaderFontSize(size - 1),
      size >= 56 ? null : () => settings.setNovelReaderFontSize(size + 1),
    ),
    readerStep(
      '行距'.i18n,
      spacing.toStringAsFixed(1),
      spacing <= 1
          ? null
          : () => settings.setNovelReaderLineSpacing(spacing - .1),
      spacing >= 5
          ? null
          : () => settings.setNovelReaderLineSpacing(spacing + .1),
    ),
    Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('阅读主题'.i18n),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final entry in AppColor.novelThemes.entries)
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: entry.value.first,
                    foregroundColor: entry.value.last,
                    side: BorderSide(
                      color: entry.value.last.withValues(alpha: .25),
                    ),
                  ),
                  tooltip: '主题 ${entry.key + 1}'.i18n,
                  onPressed: () => settings.setNovelReaderTheme(entry.key),
                  icon: settings.novelReaderTheme.value == entry.key
                      ? const Icon(Icons.check)
                      : const SizedBox.square(dimension: 24),
                ),
            ],
          ),
        ],
      ),
    ),
  ];
}
