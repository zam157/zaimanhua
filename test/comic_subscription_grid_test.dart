import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zai_x/modules/user/subscribe/comic/comic_subscribe_view.dart';

void main() {
  testWidgets('a newly updated comic leaves no gaps when moved to the front',
      (tester) async {
    final ids = List.generate(12, (i) => i);
    Widget shelf() => MaterialApp(
          home: CustomScrollView(slivers: [
            ComicSubscriptionGrid(
              crossAxisCount: 3,
              childCount: ids.length,
              itemBuilder: (_, i) => SizedBox(
                key: ValueKey(ids[i]),
                height: 200,
              ),
            ),
          ]),
        );

    List<Offset> positions() => ids
        .take(6)
        .map((id) => tester.getTopLeft(find.byKey(ValueKey(id))))
        .toList();

    await tester.pumpWidget(shelf());
    final original = positions();
    expect(original.map((p) => p.dy), [0, 0, 0, 218, 218, 218]);

    // The middle card of the second row becomes the most recent update.
    ids.insert(0, ids.removeAt(4));
    await tester.pumpWidget(shelf());
    await tester.pumpAndSettle();
    expect(positions(), original);
  });
}
