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
              "Into Downloads › Tinta, restore it from there",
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
              "A Letöltések › Tinta mappába, innen töltheted vissza",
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
              "In Downloads › Tinta, von dort wiederherstellen",
          "auto_found_title": "Frühere Einstellungen gefunden",
          "auto_found_body":
              "Wiederherstellen? Designs, Umbenennungen, ausgeblendete Stunden und mehr. Die App startet neu.",
          "auto_found_no": "Nein danke",
        },
      };

  String get backupI18n => localize(this, _t);
}
