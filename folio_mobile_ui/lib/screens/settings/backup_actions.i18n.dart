import 'package:i18n_extension/i18n_extension.dart';

extension BackupLocalization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "backup_save": "Save settings to a file",
          "backup_save_sub":
              "Settings, profile picture, renamed subjects. No grades or password.",
          "backup_restore": "Restore from a file",
          "backup_restore_sub": "After reinstalling or on a new phone",
          "backup_share_subject": "Tinta backup",
          "backup_failed": "Couldn't do it, please try again.",
          "backup_not_valid": "This isn't a Tinta backup file.",
          "restore_q_title": "Restore settings?",
          "restore_q":
              "Your current settings, profile picture and renames will be replaced by the ones in the file. The app restarts.",
          "restore_confirm": "Restore",
          "cancel": "Cancel",
          "auto_backup": "Automatic backup",
          "auto_backup_sub_ios":
              "Kept on this phone only, even after deleting the app",
          "auto_backup_sub_android":
              "Encrypted into Documents › Tinta, stays even after deleting the app",
          "auto_android_title": "Used Tinta on this phone before?",
          "auto_android_body":
              "If automatic backup was on, your settings are waiting in Documents › Tinta. Pick the file there and everything comes back.",
          "auto_android_pick": "Pick it",
          "backup_other_account":
              "This backup was made with another account, it can't be opened with this one.",
          "auto_found_title": "Found your earlier settings",
          "auto_found_body":
              "Restore them? Themes, renames, hidden lessons and the rest. The app restarts.",
          "auto_found_no": "No thanks",
        },
        "hu-HU": {
          "backup_save": "Beállítások mentése fájlba",
          "backup_save_sub":
              "Beállítások, profilkép, átnevezések. Jegyek és jelszó nincsenek benne.",
          "backup_restore": "Visszatöltés fájlból",
          "backup_restore_sub": "Újratelepítés után vagy új telefonon",
          "backup_share_subject": "Tinta-mentés",
          "backup_failed": "Ez most nem sikerült, próbáld újra.",
          "backup_not_valid": "Ez nem Tinta-mentés.",
          "restore_q_title": "Visszatöltöd a beállításokat?",
          "restore_q":
              "A mostani beállításaid, a profilképed és az átnevezéseid helyére a fájlban lévők kerülnek. Az app újraindul.",
          "restore_confirm": "Visszatöltés",
          "cancel": "Mégse",
          "auto_backup": "Automatikus mentés",
          "auto_backup_sub_ios":
              "Csak ezen a telefonon marad meg, az app törlése után is",
          "auto_backup_sub_android":
              "Titkosítva a Dokumentumok › Tinta mappába, az app törlése után is megmarad",
          "auto_android_title": "Használtad már a Tintát ezen a telefonon?",
          "auto_android_body":
              "Ha be volt kapcsolva az automatikus mentés, a beállításaid a Dokumentumok › Tinta mappában várnak. Ott válaszd ki a fájlt, és minden visszajön.",
          "auto_android_pick": "Kiválasztom",
          "backup_other_account":
              "Ezt a mentést egy másik fiókkal készítették, ezzel a fiókkal nem nyitható meg.",
          "auto_found_title": "Megtaláltam a korábbi beállításaidat",
          "auto_found_body":
              "Visszaállítsam őket? Témák, átnevezések, elrejtett órák és a többi. Az app újraindul.",
          "auto_found_no": "Nem kell",
        },
        "de-DE": {
          "backup_save": "Einstellungen in Datei sichern",
          "backup_save_sub":
              "Einstellungen, Profilbild, Umbenennungen. Keine Noten, kein Passwort.",
          "backup_restore": "Aus Datei wiederherstellen",
          "backup_restore_sub": "Nach Neuinstallation oder auf neuem Handy",
          "backup_share_subject": "Tinta-Sicherung",
          "backup_failed": "Das hat nicht geklappt, bitte erneut versuchen.",
          "backup_not_valid": "Das ist keine Tinta-Sicherung.",
          "restore_q_title": "Einstellungen wiederherstellen?",
          "restore_q":
              "Deine aktuellen Einstellungen, dein Profilbild und deine Umbenennungen werden durch die aus der Datei ersetzt. Die App startet neu.",
          "restore_confirm": "Wiederherstellen",
          "cancel": "Abbrechen",
          "auto_backup": "Automatische Sicherung",
          "auto_backup_sub_ios":
              "Bleibt nur auf diesem Handy, auch nach dem Löschen der App",
          "auto_backup_sub_android":
              "Verschlüsselt in Dokumente › Tinta, bleibt auch nach dem Löschen der App",
          "auto_android_title": "Tinta schon mal auf diesem Handy benutzt?",
          "auto_android_body":
              "Wenn die automatische Sicherung an war, warten deine Einstellungen in Dokumente › Tinta. Wähle dort die Datei aus und alles ist wieder da.",
          "auto_android_pick": "Auswählen",
          "backup_other_account":
              "Diese Sicherung stammt von einem anderen Konto und lässt sich mit diesem nicht öffnen.",
          "auto_found_title": "Frühere Einstellungen gefunden",
          "auto_found_body":
              "Wiederherstellen? Designs, Umbenennungen, ausgeblendete Stunden und mehr. Die App startet neu.",
          "auto_found_no": "Nein danke",
        },
      };

  String get backupI18n => localize(this, _t);
}
