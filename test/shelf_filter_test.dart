import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/bookshelf/shelf_filter.dart';

void main() {
  for (final compact in [true, false]) {
    testWidgets(
        'Filter ink follows the pill while edge taps open the ${compact ? "sheet" : "menu"}',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [
          modern.GlobalMaterialLocalizations.delegate
        ],
        home: Scaffold(
            body: MaterialRegion(
                child: Center(
                    child: ShelfFilter<int>(
          types: const {0: '全部', 1: '完结'},
          value: 0,
          tooltip: '状态',
          compact: compact,
          active: !compact,
          onSelected: (_) {},
        )))),
      ));
      final button = find.byType(modern.FilledButton);
      final target = tester.getRect(button);
      expect(target.height, greaterThanOrEqualTo(48));
      final gesture =
          await tester.startGesture(target.topCenter + const Offset(0, 2));
      await tester.pump(const Duration(milliseconds: 100));
      final ink =
          find.descendant(of: button, matching: find.byType(modern.InkWell));
      final surface =
          find.descendant(of: button, matching: find.byType(modern.Material));
      expect(tester.getRect(ink), tester.getRect(surface));
      expect(tester.getSize(ink).height, lessThan(target.height));
      expect(
          tester.widget<modern.Material>(surface).shape, isA<StadiumBorder>());
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('完结'), findsOneWidget);
    });
  }
}
