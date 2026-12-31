import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/dialog_utils.dart';
import 'package:zai_x/widgets/image_viewer.dart';

void main() {
  testWidgets('Image preview opens, pages and closes in isolation', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('open'))),
    );
    const images = [
      'assets/images/vip_comic.png',
      'assets/images/vip_chapter.png',
    ];
    final context = tester.element(find.text('open'));
    await tester.runAsync(() async {
      for (final path in images) {
        await precacheImage(FileImage(File(path)), context);
      }
    });
    if (!context.mounted) fail('Preview host was disposed');
    DialogUtils.showImageViewer(1, images, context: context);
    await tester.pumpAndSettle();
    expect(find.text('2/2'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);
    await tester.tap(find.byType(PageView));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byType(ImageViewer), findsNothing);
  });
}
