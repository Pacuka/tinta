import 'package:i18n_extension/i18n_extension.dart';

extension Localization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          // base page
          "goal_planner_title": "Goal Planning",
          "almost_there": "Almost there! Keep going!",
          "goal_fresh": "The goal is set, the grades are still on their way.",
          "progress_title": "Progress",
          "started_with": "Started with:",
          "current": "Current:",
          "your_goal": "Your goal:",
          "goal_label": "Your goal",
          "start_short": "at start",
          "current_short": "now",
          "cancel": "Cancel",
          "change_it": "Change it",
          "look_at_graph": "Look at this graph!",
          "thats_progress":
              "Now that's what I call progress! Push a little more, you're almost there..",
          "you_need": "You need:",
          // done modal
          "congrats_title": "🎉 Congratulations!",
          "goal_reached": "You reached your goal after %s days!",
          "started_at": "You started at",
          "improved_by": "and improved your grade by %s",
          "detailed_stats": "See my detailed stats",
          "later": "Yay! I'll see my stats later.",
          // sure delete modal
          "delete": "Delete",
          "attention": "Attention!",
          "attention_body":
              "Your goal and progress will be lost forever and cannot be restored.",
        },
        "hu-HU": {
          // base page
          "goal_planner_title": "Célkövetés",
          "almost_there": "Majdnem megvan! Így tovább!",
          "goal_fresh": "A cél megvan, a jegyek még úton vannak.",
          "progress_title": "Haladás",
          "started_with": "Így kezdődött:",
          "current": "Jelenlegi:",
          "your_goal": "Célod:",
          "goal_label": "Célod",
          "start_short": "kezdéskor",
          "current_short": "most",
          "cancel": "Mégse",
          "change_it": "Megváltoztatás",
          "look_at_graph": "Nézd meg ezt a grafikont!",
          "thats_progress":
              "Ezt nevezem haladásnak! Hajts még egy kicsit, már majdnem kész!",
          "you_need": "Szükséges:",
          // done modal
          "congrats_title": "🎉 Gratulálunk!",
          "goal_reached": "%s nap után érted el a célod!",
          "started_at": "Átlagod kezdéskor:",
          "improved_by": "Ennyit javítottál: %s!",
          "detailed_stats": "Részletes statisztikám",
          "later": "Hurrá! Megnézem máskor.",
          // sure delete modal
          "delete": "Törlés",
          "attention": "Figyelem!",
          "attention_body":
              "A kitűzött célod és a haladásod végleg törlődik, és nem lehet visszaállítani.",
        },
        "de-DE": {
          // base page
          "goal_planner_title": "Zielplanung",
          "almost_there": "Fast dort! Weitermachen!",
          "goal_fresh": "Das Ziel steht, die Noten sind noch unterwegs.",
          "progress_title": "Fortschritt",
          "started_with": "Begann mit:",
          "current": "Aktuell:",
          "your_goal": "Dein Ziel:",
          "goal_label": "Dein Ziel",
          "start_short": "am Anfang",
          "current_short": "jetzt",
          "cancel": "Abbrechen",
          "change_it": "Ändern Sie es",
          "look_at_graph": "Schauen Sie sich diese Grafik an!",
          "thats_progress":
              "Das nenne ich Fortschritt! Drücken Sie noch ein wenig, Sie haben es fast geschafft..",
          "you_need": "Du brauchst:",
          // done modal
          "congrats_title": "🎉 Glückwunsch!",
          "goal_reached": "Du hast dein Ziel nach %s Tagen erreicht!",
          "started_at": "Gesamtbewertung:",
          "improved_by": "Sie haben %s Verbesserung erreicht!",
          "detailed_stats": "Detaillierte Statistiken",
          "later": "Hurra! Ich schaue später nach.",
          // sure delete modal
          "delete": "Löschen",
          "attention": "Achtung!",
          "attention_body":
              "Ihr Ziel und Ihr Fortschritt gehen für immer verloren und können nicht wiederhergestellt werden.",
        },
      };

  String get i18n => localize(this, _t);
  String fill(List<Object> params) => localizeFill(this, params);
  String plural(int value) => localizePlural(value, this, _t);
  String version(Object modifier) => localizeVersion(modifier, this, _t);
}
