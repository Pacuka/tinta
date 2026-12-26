import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/helpers/message_drafts.dart';
import 'package:folio/models/settings.dart';
import 'package:folio_kreta_api/models/message.dart';
import 'package:folio_kreta_api/providers/message_provider.dart';
import 'package:folio_mobile_ui/pages/messages/send_message/send_message.dart';
import 'package:i18n_extension/i18n_extension.dart';
import 'package:provider/provider.dart';

Message _received(int id) => Message.fromJson({
      "azonosito": 900 + id,
      "tipus": {"kod": "BEERKEZETT"},
      "uzenet": {"azonosito": id, "feladoNev": "Nagy Anna", "targy": "Műsor"},
    });

/// An iPhone-sized screen with the keyboard open: the sheet's content is
/// taller than its room, so it scrolls.
Future<void> _open(WidgetTester tester, Message replyTo) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1.0;
  tester.view.viewInsets = const FakeViewPadding(bottom: 336);
  addTearDown(tester.view.reset);
  final settings = SettingsProvider.defaultSettings();
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider<UserProvider>(
          create: (_) => UserProvider(settings: settings)),
      ChangeNotifierProvider<MessageProvider>(
          create: (context) => MessageProvider(context: context)),
    ],
    child: MaterialApp(
      builder: (_, child) =>
          I18n(initialLocale: const Locale('hu', 'HU'), child: child!),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                SendMessageSheet.show(context, const [], replyTo: replyTo),
            child: const Text("nyit"),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text("nyit"));
  await tester.pumpAndSettle();
  expect(find.byType(SendMessageSheet), findsOneWidget);
}

void main() {
  // no disk here, only the memory
  setUp(() => MessageDrafts.instance =
      MessageDrafts(() async => throw UnsupportedError('no disk')));

  final sheet = find.byType(SendMessageSheet);
  final title = find.text("Válasz");

  testWidgets('the content scrolls with the keyboard open', (tester) async {
    await _open(tester, _received(1));
    final scroll = tester.state<ScrollableState>(find
        .descendant(of: sheet, matching: find.byType(Scrollable))
        .first);
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the whole sheet follows the finger', (tester) async {
    await _open(tester, _received(2));
    final top = tester.getTopLeft(sheet).dy;
    final gesture = await tester.startGesture(tester.getCenter(title));
    // the first points only start the drag
    for (var i = 0; i < 3; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump();
    }
    final from = tester.getTopLeft(sheet).dy;
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump();
    }
    expect(tester.getTopLeft(sheet).dy - from, closeTo(80, 1));
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(sheet).dy, top); // a short pull springs back
  });

  testWidgets('a long pull closes it', (tester) async {
    await _open(tester, _received(3));
    await tester.timedDrag(
        title, const Offset(0, 400), const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  testWidgets('a quick flick closes it', (tester) async {
    await _open(tester, _received(4));
    await tester.fling(title, const Offset(0, 90), 1500);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  testWidgets('the unsent text is still there on reopening', (tester) async {
    await _open(tester, _received(5));
    await tester.enterText(find.byType(TextField).last, "Köszönöm szépen!");
    await tester.fling(title, const Offset(0, 90), 1500);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    await tester.tap(find.text("nyit"));
    await tester.pumpAndSettle();
    expect(find.text("Köszönöm szépen!"), findsOneWidget);

    // but not in the answer to another message
    await tester.fling(title, const Offset(0, 90), 1500);
    await tester.pumpAndSettle();
    await _open(tester, _received(6));
    expect(find.text("Köszönöm szépen!"), findsNothing);
  });

  testWidgets('a failed send is told in the sheet, not behind it',
      (tester) async {
    // nobody is signed in here, so sending always fails
    await _open(tester, _received(8));
    await tester.enterText(find.byType(TextField).last, "Köszönöm!");
    await tester.tap(find.text("Küldés"));
    await tester.pumpAndSettle();
    final error = find.textContaining("Nem sikerült elküldeni");
    expect(find.descendant(of: sheet, matching: error).hitTestable(),
        findsOneWidget);
    expect(find.text("Köszönöm!"), findsOneWidget);
  });
}
