import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

typedef MessageDraft = ({String subject, String text});

/// Unsent messages, on the phone only, so they survive closing the app. One
/// per account for a new message and one per answered message.
class MessageDrafts {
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
          if (e.value case {'subject': final String s, 'text': final String t}) {
            all['${e.key}'] = (subject: s, text: t);
          }
        }
      }
    } catch (_) {} // a broken file only costs the drafts
    return _all ??= all;
  }

  Future<MessageDraft?> get(String key) async {
    await _last;
    return (await _load())[key];
  }

  /// An empty text removes the draft.
  Future<void> put(String key, MessageDraft draft) => _change((all) =>
      draft.text.trim().isEmpty ? all.remove(key) : all[key] = draft);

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
    try {
      final f = await _file();
      if (all.isEmpty) {
        if (await f.exists()) await f.delete();
        return;
      }
      final part = File('${f.path}.new');
      await part.writeAsString(
          jsonEncode({
            for (final e in all.entries)
              e.key: {'subject': e.value.subject, 'text': e.value.text},
          }),
          flush: true);
      await part.rename(f.path);
    } catch (_) {} // still there until the app is closed
  }
}
