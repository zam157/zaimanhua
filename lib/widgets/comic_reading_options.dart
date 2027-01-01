import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_x/services/app_settings_service.dart';
import 'package:zai_x/widgets/reading_options.dart';

/// Build inside the caller's SignalBuilder. Only the work panel writes overrides.
List<Widget> comicReadingOptions(
  AppSettingsService settings, {
  ComicReaderController? reader,
  bool forWork = false,
}) {
  assert(!forWork || reader != null);
  final work = forWork ? reader : null;
  final direction =
      work?.direction.value ?? settings.comicReaderDirection.value;
  final horizontal =
      direction != ReaderDirection.kUpToDown && work?.isLongComic != true;
  final dual = work?.dualPageMode ?? settings.comicReaderDualPage.value;
  return [
    if (work?.isLongComic != true)
      readingDirection(
        direction,
        work?.setDirection ??
            reader?.setGlobalDirection ??
            settings.setComicReaderDirection,
      ),
    if (horizontal) ...[
      const Divider(height: 1, indent: 16, endIndent: 16),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text('双页对开'.i18n),
                if (work != null)
                  Text(work.dualPageActive.value ? '当前：双页'.i18n : '当前：单页'.i18n),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final option in [(0, '关闭'), (1, '宽屏'), (2, '总是')])
                  ChoiceChip(
                    label: Text(option.$2.i18n),
                    selected: dual == option.$1,
                    showCheckmark: false,
                    onSelected: (_) =>
                        (work?.setDualPageMode ??
                        settings.setComicReaderDualPage)(option.$1),
                  ),
              ],
            ),
          ],
        ),
      ),
      if (dual != 0)
        SwitchListTile(
          title: Text('封面单独一页'.i18n),
          subtitle: Text('第一页不与第二页并排显示'.i18n),
          value: work?.coverAlone ?? settings.comicReaderDualPageCover.value,
          onChanged:
              work?.setCoverAlone ??
              reader?.setGlobalCoverAlone ??
              settings.setComicReaderDualPageCover,
        ),
    ],
    if (work == null || horizontal)
      SwitchListTile(
        title: Text('操作反转'.i18n),
        subtitle: Text('点击左侧下一页，右侧上一页。条漫和向下阅读不受影响'.i18n),
        value: work?.reverseInput ?? settings.comicReaderLeftHandMode.value,
        onChanged: work?.setReverseInput ?? settings.setComicReaderLeftHandMode,
      ),
    SwitchListTile(
      title: Text('翻页动画'.i18n),
      value:
          !settings.eInkMode.value &&
          (work?.pageAnimation ?? settings.comicReaderPageAnimation.value),
      onChanged: settings.eInkMode.value
          ? null
          : work?.setPageAnimation ?? settings.setComicReaderPageAnimation,
    ),
    if (work == null || horizontal)
      _zone(
        '左右翻页触控区宽度'.i18n,
        '左右两侧各占屏宽比例，点击中间区域呼出菜单'.i18n,
        work?.tapWidth ?? settings.comicReaderTapZone.value,
        work?.setTapWidth ?? settings.setComicReaderTapZone,
      ),
    if (work == null || !horizontal)
      _zone(
        '向下翻页触控区高度'.i18n,
        '顶部和底部各占屏高比例，点击顶部上一页，底部下一页，中间呼出菜单'.i18n,
        work?.tapHeight ?? settings.comicReaderTapHeight.value,
        work?.setTapHeight ?? settings.setComicReaderTapHeight,
      ),
  ];
}

Widget _zone(String title, String hint, int value, ValueChanged<int> update) =>
    Column(
      children: [
        ListTile(
          title: Text(title),
          subtitle: Text(hint),
          trailing: Text('$value%'),
        ),
        Slider(
          value: value.toDouble(),
          min: 5,
          max: 40,
          divisions: 35,
          label: '$value%',
          onChanged: (v) {
            if (v.round() != value) update(v.round());
          },
        ),
      ],
    );
