import 'package:zai_x/widgets/comic_reading_options.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_color.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_x/modules/novel/reader/novel_reader_controller.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/reading_options.dart';

Future<void> showReaderSettings(BuildContext context, Widget panel) =>
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 920),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (_) => MaterialRegion(
        transparent: true,
        child: Builder(
          builder: (context) {
            final theme = Theme.of(context);
            final colors = theme.colorScheme;
            return FractionallySizedBox(
              heightFactor: MediaQuery.sizeOf(context).height < 500 ? .95 : .82,
              child: Material(
                color: colors.surfaceContainerLow,
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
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
                        padding: const EdgeInsets.fromLTRB(24, 6, 12, 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '阅读设置'.i18n,
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            IconButton(
                              tooltip: '关闭'.i18n,
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                      Expanded(child: panel),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

class _Sections extends StatelessWidget {
  const _Sections(this.primary, this.secondary);
  final List<Widget> primary, secondary;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide =
          primary.isNotEmpty &&
          box.maxWidth >= 760 &&
          MediaQuery.textScalerOf(context).scale(16) <= 22;
      Widget column(List<Widget> items) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in items)
            Padding(padding: const EdgeInsets.only(bottom: 16), child: item),
        ],
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: column(primary)),
                  const SizedBox(width: 16),
                  Expanded(child: column(secondary)),
                ],
              )
            : column([...primary, ...secondary]),
      );
    },
  );
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        Material(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    );
  }
}

Widget _brightness(AppSettingsService settings) {
  final value = settings.readerBrightness.value;
  return _Group('屏幕亮度'.i18n, [
    Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: Row(
        children: [
          const Icon(Icons.brightness_low_outlined),
          Expanded(
            child: Slider(
              value: value < 0 ? .5 : value.clamp(.05, 1.0),
              min: .05,
              onChanged: settings.setReaderBrightness,
            ),
          ),
          Text(value < 0 ? '自动'.i18n : '${(value * 100).round()}%'),
          IconButton(
            tooltip: '跟随系统'.i18n,
            isSelected: value < 0,
            onPressed: settings.resetReaderBrightnessSetting,
            icon: const Icon(Icons.brightness_auto_outlined),
            selectedIcon: const Icon(Icons.brightness_auto),
          ),
        ],
      ),
    ),
  ]);
}

Widget _toggle(
  String label,
  bool value,
  ValueChanged<bool> change, [
  String? hint,
]) => SwitchListTile(
  title: Text(label),
  subtitle: hint == null ? null : Text(hint),
  value: value,
  onChanged: change,
);

class ComicReaderSettings extends StatelessWidget {
  const ComicReaderSettings(this.reader, {super.key});
  final ComicReaderController reader;

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      final settings = reader.settings;
      final custom = reader.preferences.value.isCustom;
      return _Sections(
        [
          Card.filled(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              title: Text('全局阅读设置'.i18n),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: comicReadingOptions(settings, reader: reader),
            ),
          ),
          Card.filled(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              title: Text('本作阅读设置'.i18n),
              subtitle: Text(custom ? '已自定义，未修改的选项跟随全局'.i18n : '跟随全局设置'.i18n),
              initiallyExpanded: true,
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...comicReadingOptions(settings, reader: reader, forWork: true),
                if (custom)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: reader.resetPreferences,
                      icon: const Icon(Icons.restore),
                      label: Text('恢复全局'.i18n),
                    ),
                  ),
              ],
            ),
          ),
          if (settings.brightnessSupported) _brightness(settings),
        ],
        [
          _Group('通用显示'.i18n, [
            _toggle('优先加载高清图'.i18n, settings.comicReaderHD.value, (value) {
              settings.setComicReaderHD(value);
              reader.loadDetail();
            }, '部分单行本可能未分页'.i18n),
            _toggle('全屏阅读'.i18n, settings.comicReaderFullScreen.value, (value) {
              settings.setComicReaderFullScreen(value);
              if (value) {
                reader.setFull();
              } else {
                reader.exitFull();
              }
            }),
            _toggle(
              '显示状态信息'.i18n,
              settings.comicReaderShowStatus.value,
              settings.setComicReaderShowStatus,
            ),
          ]),
        ],
      );
    },
  );
}

class NovelReaderSettings extends StatelessWidget {
  const NovelReaderSettings(this.reader, {super.key});
  final NovelReaderController reader;

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      final settings = reader.settings;
      final paper = AppColor.novelThemes[settings.novelReaderTheme.value]!;
      return _Sections(
        [
          _Group('文字排版'.i18n, [
            Container(
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: paper.first,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '沿着溪水向前走，忽然看见一片桃花林。微风吹过，花瓣落在水面上。'.i18n,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: settings.novelReaderFontFamily,
                  fontSize: settings.novelReaderFontSize.value.toDouble(),
                  height: settings.novelReaderLineSpacing.value,
                  color: paper.last,
                ),
              ),
            ),
            ...typographyOptions(settings),
          ]),
        ],
        [
          if (settings.brightnessSupported) _brightness(settings),
          _Group('翻页操作'.i18n, [
            readingDirection(
              settings.novelReaderDirection.value,
              reader.setDirection,
            ),
            _toggle(
              '操作反转'.i18n,
              settings.novelReaderLeftHandMode.value,
              settings.setNovelReaderLeftHandMode,
              '点击左侧下一页，右侧上一页'.i18n,
            ),
            _toggle(
              '翻页动画'.i18n,
              settings.novelReaderPageAnimation.value,
              settings.setNovelReaderPageAnimation,
            ),
            _toggle(
              '显示状态信息'.i18n,
              settings.novelReaderShowStatus.value,
              settings.setNovelReaderShowStatus,
            ),
          ]),
        ],
      );
    },
  );
}
