// ignore_for_file: use_build_context_synchronously
import 'package:http/http.dart' as http;
import 'package:folio_kreta_api/models/justification.dart';
import 'dart:convert';
import 'dart:math';

import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/models/user.dart';
import 'package:folio/helpers/seen_messages.dart';
import 'package:folio_kreta_api/client/api.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_kreta_api/demo/demo_data.dart';
import 'package:folio_kreta_api/models/message.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class MessageProvider with ChangeNotifier {
  late List<Message> _messages;
  late List<SendRecipient> _recipients;
  late BuildContext _context;
  // Bumped on every store(); a restore() that started before a store must
  // not overwrite the fresher in-memory list with an older DB snapshot.
  int _storeGen = 0;

  List<Message> get messages => _messages;
  List<SendRecipient> get recipients => _recipients;

  MessageProvider({
    List<Message> initialMessages = const [],
    required BuildContext context,
  }) {
    // Growable copy: the default const [] can't be modified by store().
    _messages = List.of(initialMessages);
    _recipients = [];
    _context = context;

    if (_messages.isEmpty) restore();
    if (_recipients.isEmpty) restoreRecipients();
  }

  Future<void> restore() async {
    String? userId = Provider.of<UserProvider>(_context, listen: false).id;

    // Load messages from the database
    if (userId != null) {
      final gen = _storeGen;
      var dbMessages =
          await Provider.of<DatabaseProvider>(_context, listen: false)
              .userQuery
              .getMessages(userId: userId);
      if (gen != _storeGen) return;
      _messages = List.of(dbMessages);
      await _applySeen(_messages);
      notifyListeners();
    }
  }

  // Fetches all types of Messages in parallel
  Future<void> fetchAll() =>
      Future.wait(MessageType.values.map((v) => fetch(type: v)));

  // Fetches Messages from the Kreta API then stores them in the database
  Future<void> fetch({MessageType type = MessageType.inbox}) async {
    // Check Message Type
    if (type == MessageType.draft) return;

    // Check User
    User? user = Provider.of<UserProvider>(_context, listen: false).user;
    if (user == null) throw "Cannot fetch Messages for User null";

    if (DemoData.isDemo(user.id)) {
      if (type == MessageType.inbox) {
        await store(DemoData.messages, type);
      }
      return;
    }

    String messageType =
        ["beerkezett", "elkuldott", "torolt"].elementAt(type.index);

    // Get messages
    List? messagesJson = await Provider.of<KretaClient>(_context, listen: false)
        .getAPI(KretaAPI.messages(messageType));
    if (messagesJson == null) throw "Cannot fetch Messages for User ${user.id}";

    final known = {
      for (final m
          in await Provider.of<DatabaseProvider>(_context, listen: false)
              .userQuery
              .getMessages(userId: user.id))
        m.id: m
    };

    // Parse messages
    List<Message> messages = [];
    await Future.wait(List.generate(messagesJson.length, (index) {
      return () async {
        Map message = messagesJson.cast<Map>()[index];
        try {
          Map? messageJson = Message.reuseDetail(
                  known[message["azonosito"]], message, type) ??
              await Provider.of<KretaClient>(_context, listen: false)
                  .getAPI(KretaAPI.message(message["azonosito"].toString()));
          if (messageJson != null) {
            messages.add(Message.fromJson(messageJson, forceType: type));
          }
        } catch (e) {
          // One broken message must not drop the whole folder.
          // ignore: avoid_print
          print("WARNING: skipped $messageType message: ${e.runtimeType}");
        }
      }();
    }));

    await _applySeen(messages);
    await store(messages, type);
  }

  Future<void> _applySeen(List<Message> messages) async {
    final seen = await SeenMessages.load();
    for (final m in messages) {
      if (seen.contains(m.id)) m.seen = true;
    }
  }

  /// Marks a message read, locally and in KRÉTA (same call as the official
  /// app: POST postaladaelemek/olvasott), and updates unread counts.
  Future<void> markSeen(Message message) async {
    if (message.seen) return;
    message.seen = true;
    notifyListeners();
    await SeenMessages.add(message.id);

    final user = Provider.of<UserProvider>(_context, listen: false).user;
    if (user == null || DemoData.isDemo(user.id)) return;
    await Provider.of<KretaClient>(_context, listen: false).postAPI(
      KretaAPI.messages("olvasott"),
      json: false,
      body: jsonEncode({
        "isOlvasott": true,
        "postaladaElemAzonositoLista": [message.id],
      }),
      headers: {
        "content-type": "application/json",
        "X-Uzenet-Lokalizacio": "hu-HU",
      },
    );
  }

  /// Kukába teszi ([trash] = true) vagy visszaállítja a kukából az üzeneteket
  /// (POST postaladaelemek/kuka, mint a hivatalos app), aztán frissít.
  /// `true`, ha a KRÉTA elfogadta.
  Future<bool> setTrashed(List<Message> messages, {bool trash = true}) async {
    if (messages.isEmpty) return false;
    final user = Provider.of<UserProvider>(_context, listen: false).user;
    if (user == null) return false;
    final from = messages.first.type ?? MessageType.inbox;
    if (DemoData.isDemo(user.id)) {
      _messages.removeWhere((m) => messages.any((x) => x.id == m.id));
      notifyListeners();
      return true;
    }
    final res = await Provider.of<KretaClient>(_context, listen: false).postAPI(
      KretaAPI.messages("kuka"),
      json: false,
      rawResponse: true,
      body: jsonEncode({
        "isKuka": trash,
        "postaladaElemAzonositoLista": [for (final m in messages) m.id],
      }),
      headers: {
        "content-type": "application/json",
        "X-Uzenet-Lokalizacio": "hu-HU",
      },
    );
    final ok = res is http.Response && res.statusCode >= 200 && res.statusCode < 300;
    // Visszaállításnál a KRÉTA az eredeti mappába teszi (beérkezett/elküldött).
    if (ok) {
      await _refetch(trash
          ? [from, MessageType.trash]
          : [MessageType.trash, MessageType.inbox, MessageType.sent]);
    }
    return ok;
  }

  /// Végleg törli a kukában lévő üzeneteket (DELETE postaladaelemek/torles).
  Future<bool> deletePermanently(List<Message> messages) async {
    if (messages.isEmpty) return false;
    final user = Provider.of<UserProvider>(_context, listen: false).user;
    if (user == null) return false;
    if (DemoData.isDemo(user.id)) {
      _messages.removeWhere((m) => messages.any((x) => x.id == m.id));
      notifyListeners();
      return true;
    }
    final ids = [for (final m in messages) "postaladaElemAzonositok=${m.id}"];
    final status = await Provider.of<KretaClient>(_context, listen: false)
        .deleteAPI("${KretaAPI.messages("torles")}?isKuka=true&${ids.join("&")}");
    final ok = status is int && status >= 200 && status < 300;
    if (ok) await _refetch([MessageType.trash]);
    return ok;
  }

  Future<void> _refetch(List<MessageType> types) async {
    for (final t in types.toSet()) {
      try {
        await fetch(type: t);
      } catch (_) {}
    }
  }

  // Stores Messages in the database
  Future<void> store(List<Message> messages, MessageType type) async {
    _storeGen++;
    // Only store the specified type
    _messages.removeWhere((m) => m.type == type);
    _messages.addAll(messages);

    User? user = Provider.of<UserProvider>(_context, listen: false).user;
    if (user == null) throw "Cannot store Messages for User null";

    String userId = user.id;
    await Provider.of<DatabaseProvider>(_context, listen: false)
        .userStore
        .storeMessages(_messages, userId: userId);

    notifyListeners();
  }

  // restore recipients
  Future<void> restoreRecipients() async {
    String? userId = Provider.of<UserProvider>(_context, listen: false).id;

    // Load messages from the database
    if (userId != null) {
      var dbRecipients =
          await Provider.of<DatabaseProvider>(_context, listen: false)
              .userQuery
              .getRecipients(userId: userId);
      _recipients = dbRecipients;
      notifyListeners();
    }
  }

  /// True if the school does not let this user start a new message
  /// (KRÉTA lists no addressable recipient type).
  bool newMessagesBlocked = false;

  // Fetches all recipient types in a single round-trip (3 parallel requests).
  // Previously this called fetchRecipients() once per AddresseeType, which
  // duplicated the same 3 API calls for each type.
  Future<void> fetchAllRecipients() async {
    User? user = Provider.of<UserProvider>(_context, listen: false).user;
    if (user == null) throw "Cannot fetch Recipients for User null";

    if (DemoData.isDemo(user.id)) return;

    final kreta = Provider.of<KretaClient>(_context, listen: false);

    // What this user may address at all. Many schools let students only
    // reply to a teacher's message: then this list is empty and the
    // teacher/directorate lists answer 403 ("Címzett konfiguráció nem
    // engedélyezett"). Seen live on a student account, 2026-12-12.
    final allowed = await kreta.getAPI(KretaAPI.availableCategories);
    newMessagesBlocked = allowed is List && allowed.isEmpty;
    if (newMessagesBlocked) {
      _recipients = [];
      notifyListeners();
      return;
    }

    // Fetch categories, teachers and directorate in parallel
    final results = await Future.wait([
      kreta.getAPI(KretaAPI.recipientCategories),
      kreta.getAPI(KretaAPI.recipientTeachers),
      kreta.getAPI(KretaAPI.recipientDirectorate),
    ]);

    List? availableCategoriesJson = results[0];
    List? recipientTeachersJson = results[1];
    List? recipientDirectorateJson = results[2];

    if (availableCategoriesJson == null ||
        recipientTeachersJson == null ||
        recipientDirectorateJson == null) {
      throw "Cannot fetch Recipients for User ${user.id}";
    }

    Map<AddresseeType, SendRecipientType> addressable = {};
    for (var e in availableCategoriesJson) {
      switch (e['kod']) {
        case 'TANAR':
          addressable
              .addAll({AddresseeType.teachers: SendRecipientType.fromJson(e)});
          break;
        case 'IGAZGATOSAG':
          addressable.addAll(
              {AddresseeType.directorate: SendRecipientType.fromJson(e)});
          break;
        default:
          break;
      }
    }

    List<SendRecipient> recipients = [];

    if (addressable.containsKey(AddresseeType.teachers)) {
      recipients.addAll(recipientTeachersJson.map((e) =>
          SendRecipient.fromJson(e, addressable[AddresseeType.teachers]!)));
    }
    if (addressable.containsKey(AddresseeType.directorate)) {
      recipients.addAll(recipientDirectorateJson.map((e) =>
          SendRecipient.fromJson(e, addressable[AddresseeType.directorate]!)));
    }

    _recipients = recipients;
    await Provider.of<DatabaseProvider>(_context, listen: false)
        .userStore
        .storeRecipients(_recipients, userId: user.id);
    notifyListeners();
  }

  // send message; [replyTo]: answers that message, [recipients] stay empty
  Future<String?> sendMessage({
    List<SendRecipient> recipients = const [],
    Message? replyTo,
    String subject = "Nincs tárgy",
    required String messageText,
    List<UploadedFile> attachments = const [],
  }) async {
    User? user = Provider.of<UserProvider>(_context, listen: false).user;
    if (user == null) throw "Cannot send Message as User null";

    // for (var r in recipients) {
    //   recipientList.add({
    //     "azonosito": r.id ?? "",
    //     "kretaAzonosito": r.kretaId ?? "",
    //     "nev": r.name ?? "Teszt Lajos",
    //     "tipus": {
    //       "kod": r.type.code,
    //       "leiras": r.type.description,
    //       "azonosito": r.type.id,
    //       "nev": r.type.name,
    //       "rovidNev": r.type.shortName,
    //     }
    //   });
    // }
    final body = {
      ...messageTarget(recipients, replyTo),
      "csatolmanyok": [for (final f in attachments) messageAttachmentJson(f)],
      "azonosito": (Random().nextInt(10000) + 10000),
      "feladoNev": user.senderName,
      "feladoTitulus": user.role == Role.parent ? "Szülő" : "Diák",
      "kuldesDatum": DateTime.now().toIso8601String(),
      "targy": subject,
      "szoveg": messageText,
    };

    Map<String, String> headers = {
      "content-type": "application/json",
    };

    // Raw response: a successful send may come back with an empty body.
    final res = await Provider.of<KretaClient>(_context, listen: false).postAPI(
      KretaAPI.sendMessage,
      autoHeader: true,
      json: true,
      rawResponse: true,
      body: json.encode(body),
      headers: headers,
    );
    return sendResult(res is http.Response ? res.statusCode : null,
        res is http.Response ? res.body : null);
  }
}


/// Who a sent message goes to. A received message does not say its sender's id,
/// so a reply has no recipients, only the id of the answered message (its own
/// one, not that of the mailbox item) and KRÉTA addresses it.
Map<String, Object> messageTarget(
        List<SendRecipient> recipients, Message? replyTo) =>
    {
      "cimzettLista": [
        if (replyTo == null)
          for (final r in recipients) r.kretaJson
      ],
      if (replyTo != null) "elozoUzenetAzonosito": replyTo.messageId,
    };

/// Subject of a reply: one "Re:" however long the exchange is, and KRÉTA's
/// 100 character limit.
String replySubject(String subject) {
  final s = subject.trim();
  final re = RegExp(r'^re:', caseSensitive: false).hasMatch(s) ? s : "Re: $s";
  return re.length > 100 ? re.substring(0, 100) : re;
}

/// Maps KRÉTA's answer to a message send onto the UI result codes.
/// [status] null means no answer at all (network error, timeout).
String sendResult(int? status, String? body) {
  if (status == null) return 'send_failed';
  if (body != null && body.contains('UzenetKuldesEngedelyRule')) {
    return 'send_permission_error';
  }
  return status >= 200 && status < 300 ? 'successfully_sent' : 'send_failed';
}
