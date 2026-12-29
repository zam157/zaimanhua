import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/widgets/reader_icon_button.dart';

void main() {
  testWidgets('reader hover is round and keeps the full chapter tap target',
      (tester) async {
    var presses = 0;
    const key = ValueKey('toolbar');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    for (final density in [
      modern.VisualDensity.compact,
      modern.VisualDensity.standard
    ]) {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [
          modern.GlobalMaterialLocalizations.delegate
        ],
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: modern.Theme(
                data: modern.ThemeData(
                    hoverColor: Colors.white, visualDensity: density),
                child: modern.Material(
                  color: Colors.black,
                  child: SizedBox(
                    width: 100,
                    child: ReaderIconButton(
                      tooltip: '上一章',
                      onPressed: () => presses++,
                      icon: const SizedBox.square(dimension: 24),
                    ),
                  ),
                )),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final toolbar = find.byKey(key);
      await mouse.moveTo(tester.getCenter(toolbar));
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(toolbar);
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        int red(int x, int y) => data!.getUint8(4 * (image.width * y + x));
        final x = image.width ~/ 2;
        final y = image.height ~/ 2;
        expect(red(x, y - 15), 255);
        expect(red(x, 0), 0);
        expect(red(x, image.height - 1), 0);
        expect(red(x + 21, y), 0);
        image.dispose();
      });
      await mouse.moveTo(Offset.zero);
      await tester.tapAt(tester.getTopLeft(toolbar) + const Offset(5, 20));
      await tester.pumpAndSettle();
    }
    expect(presses, 2);
  });
}
