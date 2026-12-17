import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_mobile_ui/common/widgets/tick_tile.dart';

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(
        body: Center(child: SizedBox(width: 360, child: child)),
      ),
    );

void main() {
  testWidgets('with onOpen: row tap opens, circle tap ticks', (tester) async {
    var opened = 0;
    final ticks = <bool>[];
    await tester.pumpWidget(_wrap(TickTile(
      title: 'Házi',
      description: 'Matek, 12. oldal',
      onOpen: () => opened++,
      onTap: ticks.add,
    )));

    await tester.tap(find.text('Házi'));
    await tester.pump();
    expect(opened, 1);
    expect(ticks, isEmpty);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsNothing);

    await tester.tap(find.byKey(const ValueKey('tick_tile_circle')));
    await tester.pump();
    expect(opened, 1);
    expect(ticks, [true]);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tick_tile_circle')));
    await tester.pump();
    expect(ticks, [true, false]);
  });

  testWidgets('without onOpen: row tap still ticks', (tester) async {
    final ticks = <bool>[];
    await tester.pumpWidget(_wrap(TickTile(title: 'Saját', onTap: ticks.add)));

    await tester.tap(find.text('Saját'));
    await tester.pump();
    expect(ticks, [true]);
    expect(find.byKey(const ValueKey('tick_tile_circle')), findsNothing);
  });

  testWidgets('follows isTicked from outside', (tester) async {
    await tester.pumpWidget(_wrap(const TickTile(title: 'Házi')));
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsNothing);
    await tester.pumpWidget(_wrap(const TickTile(title: 'Házi', isTicked: true)));
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
  });
}
