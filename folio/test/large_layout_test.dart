import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/app_orientation.dart';
import 'package:folio_mobile_ui/screens/navigation/large_layout.dart';

void main() {
  setUp(() => debugLargeLayout = true);
  tearDown(() {
    debugLargeLayout = null;
    sidebarShown.value = false;
  });

  Future<void> pump(WidgetTester tester, Size size, Widget child) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: child));
  }

  Future<List<bool>> layoutAt(WidgetTester tester, Size size) async {
    late List<bool> result;
    await pump(tester, size, Builder(builder: (c) {
      result = [useLargeLayout(c), useSidebar(c), useTwoColumns(c)];
      return const SizedBox();
    }));
    return result;
  }

  testWidgets('which screen gets which layout', (tester) async {
    // phone, upright and sideways
    expect(await layoutAt(tester, const Size(400, 850)), [false, false, false]);
    expect(await layoutAt(tester, const Size(950, 420)), [false, false, false]);
    // tablet, upright and sideways
    expect(await layoutAt(tester, const Size(800, 1280)), [true, false, false]);
    expect(await layoutAt(tester, const Size(1280, 800)), [true, true, true]);
  });

  test('the side column appears where it leaves room for the page', () {
    expect(largePageLayout(700, twoColumn: false),
        (page: 700.0, sideColumn: false));
    expect(largePageLayout(1048, twoColumn: false),
        (page: 668.0, sideColumn: true));
    expect(largePageLayout(1600, twoColumn: false),
        (page: 760.0, sideColumn: true));
    // home and grades have a second column of their own
    expect(largePageLayout(1048, twoColumn: true),
        (page: 1048.0, sideColumn: false));
  });

  testWidgets('PhoneColumn: narrow on a tablet, untouched on a phone',
      (tester) async {
    const page = PhoneColumn(child: SizedBox.expand(key: Key('page')));
    await pump(tester, const Size(1280, 800), page);
    expect(tester.getSize(find.byKey(const Key('page'))), const Size(720, 800));
    await pump(tester, const Size(400, 850), page);
    expect(tester.getSize(find.byKey(const Key('page'))), const Size(400, 850));
  });

  testWidgets('the empty sides scroll the page but press nothing',
      (tester) async {
    var taps = 0;
    final scroll = ScrollController();
    await pump(
        tester,
        const Size(1280, 800),
        PhoneColumn(
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              for (var i = 0; i < 40; i++)
                GestureDetector(
                  onTap: () => taps++,
                  child: Container(height: 60, color: Colors.blue),
                ),
            ],
          ),
        ));
    for (final x in [60.0, 1220.0]) {
      scroll.jumpTo(0);
      await tester.dragFrom(Offset(x, 500), const Offset(0, -200));
      await tester.pump();
      expect(scroll.offset, greaterThan(100));
      await tester.tapAt(Offset(x, 300));
    }
    expect(taps, 0);
    await tester.tapAt(const Offset(640, 300));
    expect(taps, 1);
  });

  testWidgets('message bars: a small box on a tablet, wide on a phone',
      (tester) async {
    Future<double> barWidth(Size size) async {
      await pump(
          tester,
          size,
          LargeSnackBars(
              child: Scaffold(
                  key: UniqueKey(),
                  body: Builder(
                      builder: (c) => TextButton(
                          onPressed: () => ScaffoldMessenger.of(c).showSnackBar(
                              const SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  content: SizedBox(
                                      key: Key('bar'), height: 20))),
                          child: const Text('go'))))));
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      final w = tester.getSize(find.byKey(const Key('bar'))).width;
      ScaffoldMessenger.of(tester.element(find.text('go'))).clearSnackBars();
      await tester.pumpAndSettle();
      return w;
    }

    expect(await barWidth(const Size(1280, 800)), lessThan(480));
    expect(await barWidth(const Size(590, 900)), greaterThan(500));
  });

  testWidgets('popups keep clear of the sidebar only while it is shown',
      (tester) async {
    late MediaQueryData mq;
    await pump(
        tester,
        const Size(1280, 800),
        LargePopupArea(
          child: Builder(builder: (c) {
            mq = MediaQuery.of(c);
            return const SizedBox();
          }),
        ));
    expect(mq.displayFeatures, isEmpty);
    sidebarShown.value = true;
    await tester.pump();
    expect(mq.displayFeatures.single.bounds,
        const Rect.fromLTWH(0, 0, kSidebarWidth, 800));
  });

  test('only a big display may turn', () {
    // Redmi-size phone, upright and sideways
    expect(AppOrientation.isLarge(const Size(1220, 2712), 3), isFalse);
    expect(AppOrientation.isLarge(const Size(2712, 1220), 3), isFalse);
    // 1920x1200 tablet at 240 dpi
    expect(AppOrientation.isLarge(const Size(1920, 1200), 1.5), isTrue);
    expect(AppOrientation.isLarge(Size.zero, 0), isFalse);
  });
}
