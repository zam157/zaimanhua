import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/widgets/reader_controls.dart';
import 'package:zai_x/widgets/reader_directory.dart';
import 'package:zai_x/widgets/reader_icon_button.dart';

const preview = bool.fromEnvironment('READER_PREVIEW');

Future<void> capture(WidgetTester tester, String name) async {
  if (!preview) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('screen')));
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('build/reader-$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets(
      'Reader controls keep the reading surface accessible and directory selection intact',
      (tester) async {
    if (preview) {
      await tester.runAsync(() async {
        for (final font in {
          AppStyle.appFontFamily: 'assets/fonts/SourceHanSansSC-Medium.otf',
          'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
          'packages/remixicon/remix': 'packages/remixicon/fonts/remix.ttf',
        }.entries) {
          await (FontLoader(font.key)..addFont(rootBundle.load(font.value)))
              .load();
        }
      });
    }
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var taps = 0, selected = -1, favorites = 0, previous = 0, comments = 0;
    double? seek;
    for (final (width, height, scale) in [
      (320, 700, 1.8),
      (360, 800, 1.0),
      (700, 320, 1.8),
      (840, 900, 1.0),
      (1280, 720, 1.0),
      (1920, 1080, 1.0),
      (2560, 1392, 1.0)
    ]) {
      final size = Size(width.toDouble(), height.toDouble());
      await tester.binding.setSurfaceSize(size);
      final novel = width == 840;
      final external = width == 700;
      await tester.pumpWidget(MaterialApp(
        theme: width == 360 ? AppStyle.lightTheme : AppStyle.darkTheme,
        localizationsDelegates: const [
          modern.GlobalMaterialLocalizations.delegate
        ],
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child:
                RepaintBoundary(key: const ValueKey('screen'), child: child)),
        home: Scaffold(
            body: Builder(
                builder: (context) => Stack(children: [
                      Positioned.fill(
                          child: GestureDetector(
                              onTap: () => taps++,
                              child:
                                  const ColoredBox(color: Color(0xff000000)))),
                      ReaderControls(
                        visible: true,
                        reduceMotion: false,
                        book: '海边的夏天与迟来的信',
                        brightness: Theme.of(context).brightness,
                        title: '第 18 章',
                        onBack: () {},
                        hide: () {},
                        previous: () => previous++,
                        next: () {},
                        settings: () {},
                        comments: novel || external ? null : () => comments++,
                        commentCount: 1234,
                        toggleFavorite: external ? () => favorites++ : null,
                        favorite: false,
                        directory: () => showReaderDirectory(context,
                            count: 50,
                            current: 17,
                            title: (i) => '第 ${i + 1} 章　海边的夏天',
                            subtitle: (i) => '第三卷',
                            onSelect: (i) => selected = i),
                        progress: novel
                            ? ReaderProgress(
                                value: .42, onChanged: (v) => seek = v)
                            : ReaderProgress(
                                value: 11,
                                pages: 32,
                                pageLabel: '12–13',
                                onChanged: (v) => seek = v),
                      ),
                    ]))),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final scheme = modern.Theme.of(tester.element(find.byType(modern.Slider)))
          .colorScheme;
      expect(
          scheme.brightness, width == 360 ? Brightness.light : Brightness.dark);
      expect(
          tester
              .widget<modern.AppBar>(find.byType(modern.AppBar))
              .backgroundColor,
          scheme.surfaceContainer);
      expect(find.text(novel ? '42%' : '12–13'), findsOneWidget);
      expect(find.byType(ReaderIconButton),
          findsNWidgets(novel || external ? 2 : 3));
      await tester.tapAt(size.center(Offset.zero));
      expect(find.text('第 18 章'), findsOneWidget);
      if (!novel) expect(find.text('32'), findsOneWidget);
      await tester.tap(find.byTooltip('上一章'));
      if (external) await tester.tap(find.byTooltip('收藏'));
      if (width == 700) await capture(tester, 'landscape');
      if (width == 360) {
        await capture(tester, 'phone');
        await tester.tap(find.byType(ReaderIconButton).at(1));
        final slider = find.byType(modern.Slider);
        await tester.tapAt(tester.getTopLeft(slider) + const Offset(11, 22));
        expect(seek, 0);
        await tester.tapAt(tester.getTopRight(slider) + const Offset(-11, 22));
        expect(seek, 31);
      }
      await tester.tap(find.byType(ReaderIconButton).first);
      await tester.pumpAndSettle();
      expect(find.text('18 / 50'), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (width == 360) await capture(tester, 'chapters');
      selected = -1;
      await tester.tap(find.text('第 18 章　海边的夏天').first);
      await tester.pumpAndSettle();
      expect(selected, 17);
    }
    expect(taps, 7);
    expect(previous, 7);
    expect(comments, 1);
    expect(favorites, 1);
  });
}
