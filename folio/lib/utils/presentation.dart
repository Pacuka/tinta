/// Bemutató mód: hides real names (teachers, class master) when the user
/// shows the app to others. Mirrors SettingsProvider.presentationMode so
/// widgets without the provider can use it too.
class Presentation {
  static bool on = false;

  static const teacherPlaceholder = "Tanár";

  /// [name] as it should appear on screen.
  static String teacher(String? name) =>
      on ? teacherPlaceholder : (name ?? "");
}
