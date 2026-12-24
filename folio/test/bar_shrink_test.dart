import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:folio_mobile_ui/screens/navigation/bar_shrink.dart';

const _physics = TintaScrollPhysics(parent: AlwaysScrollableScrollPhysics());

/// Like the home page: a pinned header, and a list under it that has its own
/// scroll position.
Future<List<bool>> _pump(WidgetTester t, BarShrink bar) async {
  final changes = <bool>[];
  bar.addListener(() => changes.add(bar.value));
  await t.pumpWidget(MaterialApp(
    theme: ThemeData(platform: TargetPlatform.iOS),
    home: Scaffold(
      body: NotificationListener<ScrollUpdateNotification>(
        onNotification: bar.onScroll,
        child: NestedScrollView(
          physics: _physics,
          headerSliverBuilder: (_, __) => [
            const SliverAppBar(
              pinned: true,
              bottom: PreferredSize(
                preferredSize: Size.fromHeight(50),
                child: SizedBox(height: 50),
              ),
            ),
          ],
          body: ListView.builder(
            physics: _physics,
            itemCount: 100,
            itemBuilder: (_, i) => SizedBox(height: 60, child: Text('$i')),
          ),
        ),
      ),
    ),
  ));
  return changes;
}

Future<void> _flick(WidgetTester t, double step) async {
  final g = await t.startGesture(const Offset(300, 300));
  var ts = Duration.zero;
  for (var i = 0; i < 8; i++) {
    ts += const Duration(milliseconds: 8);
    await g.moveBy(Offset(0, step), timeStamp: ts);
    await t.pump(const Duration(milliseconds: 8));
  }
  await g.up(timeStamp: ts);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('a flick down from the top shrinks the bar once', (t) async {
    final changes = await _pump(t, BarShrink());
    await _flick(t, -24);
    expect(changes, [true]);
  });

  testWidgets('a flick back up restores it once', (t) async {
    final changes = await _pump(t, BarShrink());
    await _flick(t, -24);
    await _flick(t, 24);
    expect(changes, [true, false]);
  });
}
