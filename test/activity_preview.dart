import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/app/app_style.dart';

const _enabled = bool.fromEnvironment('ACTIVITY_PREVIEW');
const previewKey = ValueKey('activity-preview');

Future<void> preparePreview(WidgetTester tester) async {
  if (!_enabled) return;
  await tester.runAsync(() async {
    for (final font in {
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
      AppStyle.appFontFamily: 'assets/fonts/SourceHanSansSC-Medium.otf',
      'packages/remixicon/remix': 'packages/remixicon/fonts/remix.ttf'
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });
}

Future<void> capturePreview(
    WidgetTester tester, String name, double width) async {
  if (!_enabled) return;
  final boundary =
      tester.renderObject<RenderRepaintBoundary>(find.byKey(previewKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('build/$name-${width.toInt()}.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
