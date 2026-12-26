import 'package:i18n_extension/i18n_extension.dart';

extension Localization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "Messages": "Messages",
          "Inbox": "Inbox",
          "Sent": "Sent",
          "Trash": "Trash",
          "Draft": "Draft",
          "empty": "You have no messages.",
          "empty_drafts": "No drafts.",
          "draft_deleted": "Draft deleted",
          "delete_draft": "Delete draft",
          "undo": "Undo",
          "no_recipient": "No recipient",
          "Send": "Send",
          "new_message_blocked": "Your school doesn't let you start a new message in KRÉTA, only reply to your teachers' messages.",
          "recipients_failed": "Couldn't load the recipients. You may be offline, or your school may have turned off messaging.",
        },
        "hu-HU": {
          "Messages": "Üzenetek",
          "Inbox": "Beérkezett",
          "Sent": "Elküldött",
          "Trash": "Kuka",
          "Draft": "Piszkozat",
          "empty": "Nincsenek üzeneteid.",
          "empty_drafts": "Nincs piszkozat.",
          "draft_deleted": "Piszkozat törölve",
          "delete_draft": "Piszkozat törlése",
          "undo": "Visszavonás",
          "no_recipient": "Nincs címzett",
          "Send": "Küldés",
          "new_message_blocked": "Az iskolád a KRÉTA-ban nem enged új üzenetet írni, csak a tanárok üzeneteire válaszolni.",
          "recipients_failed": "Nem sikerült betölteni a címzetteket. Lehet, hogy nincs net, vagy az iskolád kikapcsolta az üzenetküldést.",
        },
        "de-DE": {
          "Messages": "Nachrichten",
          "Inbox": "Posteingang",
          "Sent": "Gesendet",
          "Trash": "Müll",
          "Draft": "Entwurf",
          "empty": "Sie haben keine Nachrichten.",
          "empty_drafts": "Keine Entwürfe.",
          "draft_deleted": "Entwurf gelöscht",
          "delete_draft": "Entwurf löschen",
          "undo": "Rückgängig",
          "no_recipient": "Kein Empfänger",
          "Send": "Senden",
          "new_message_blocked": "Deine Schule erlaubt in KRÉTA keine neuen Nachrichten, nur Antworten auf Nachrichten deiner Lehrer.",
          "recipients_failed": "Die Empfänger konnten nicht geladen werden. Vielleicht bist du offline, oder deine Schule hat Nachrichten deaktiviert.",
        },
      };

  String get i18n => localize(this, _t);
  String fill(List<Object> params) => localizeFill(this, params);
  String plural(int value) => localizePlural(value, this, _t);
  String version(Object modifier) => localizeVersion(modifier, this, _t);
}

