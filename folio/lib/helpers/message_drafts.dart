import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class MessageDraft {
  MessageDraft({
    this.subject = '',
    required this.text,
    this.name = '',
    this.to = const [],
    DateTime? saved,
  }) : saved = saved ?? DateTime.now();

  final String subject;
  final String text;

  /// Who it is for, as shown in the list.
  final String name;

  /// Ids of the picked recipients; empty for an answer.
  final List<int> to;
  final DateTime saved;

  static MessageDraft? fromJson(Object? json) => switch (json) {
        {'subject': final String subject, 'text': final String text} =>
          MessageDraft(
            subject: subject,
            text: text,
            name: json['name'] is String ? json['name'] as String : '',
            to: json['to'] is List
                ? (json['to'] as List).whereType<int>().toList()
                : const [],
            saved: DateTime.tryParse('${json['saved']}'),
          ),
        _ => null,
      };

  Map<String, Object> toJson() => {
        'subject': subject,
        'text': text,
        'name': name,
        'to': to,
        'saved': saved.toIso8601String(),
      };

  bool sameContent(MessageDraft? other) =>
      other != null &&
      subject == other.subject &&
      text == other.text &&
      listEquals(to, other.to);
}

/// Unsent messages, on the phone only, so they survive closing the app. One
/// per account for a new message and one per answered message.
class MessageDrafts with ChangeNotifier {
  MessageDrafts(this._dir);

  /// Tests replace it.
  static MessageDrafts instance = MessageDrafts(getApplicationSupportDirectory);

  final Future<Directory> Function() _dir;
  Map<String, MessageDraft>? _all;
  Future<void>? _last;

  static String key(String userId, String? replyToId) =>
      '$userId/${replyToId ?? 'new'}';

  Future<File> _file() async =>
      File('${(await _dir()).path}/message_drafts.json');

  Future<Map<String, MessageDraft>> _load() async {
    if (_all case final all?) return all;
    final all = <String, MessageDraft>{};
    try {
      final f = await _file();
      if (await f.exists()) {
        final json = jsonDecode(await f.readAsString()) as Map;
        for (final e in json.entries) {
          final draft = MessageDraft.fromJson(e.value);
          if (draft != null) all['${e.key}'] = draft;
        }
      }
    } catch (_) {} // a broken file only costs the drafts
    return _all ??= all;
  }

  Future<MessageDraft?> get(String key) async {
    await _last;
    return (await _load())[key];
  }

  /// The account's drafts by key; empty until [load] is done.
  Map<String, MessageDraft> of(String userId) => {
        for (final e in (_all ?? const <String, MessageDraft>{}).entries)
          if (e.key.startsWith('$userId/')) e.key: e.value,
      };

  Future<void> load() async {
    await _load();
    notifyListeners();
  }

  /// An empty draft is removed. The subject of an answer is filled in by the
  /// app, so that alone is not a draft. Only opening one keeps its date.
  Future<void> put(String key, MessageDraft draft) => _change((all) {
        final empty = draft.text.trim().isEmpty &&
            (!key.endsWith('/new') || draft.subject.trim().isEmpty);
        if (empty) {
          all.remove(key);
        } else if (!draft.sameContent(all[key])) {
          all[key] = draft;
        }
      });

  Future<void> remove(String key) => _change((all) => all.remove(key));

  /// After signing out nothing of the account may stay on the phone.
  Future<void> removeUser(String userId) =>
      _change((all) => all.removeWhere((k, _) => k.startsWith('$userId/')));

  /// One after the other, so an older one can't land last.
  Future<void> _change(void Function(Map<String, MessageDraft>) edit) {
    final before = _last;
    return _last =
        before == null ? _write(edit) : before.then((_) => _write(edit));
  }

  Future<void> _write(void Function(Map<String, MessageDraft>) edit) async {
    final all = await _load();
    edit(all);
    notifyListeners();
    try {
      final f = await _file();
      if (all.isEmpty) {
        if (await f.exists()) await f.delete();
        return;
      }
      final part = File('${f.path}.new');
      await part.writeAsString(
          jsonEncode({
            for (final e in all.entries) e.key: e.value.toJson(),
          }),
          flush: true);
      await part.rename(f.path);
    } catch (_) {} // still there until the app is closed
  }
}
