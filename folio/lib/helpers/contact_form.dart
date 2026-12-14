import 'dart:convert';

/// Checks for the "Elérhetőség" (e-mail + phone) form on the profile page.
/// KRÉTA's own rules are unknown, so these only catch obvious typos.

/// null = OK. An empty e-mail is allowed (KRÉTA decides).
String? contactEmailProblem(String email) {
  final e = email.trim();
  if (e.isEmpty) return null;
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(e);
  return ok ? null : "contact_bad_email";
}

/// null = OK. An empty phone number is allowed (KRÉTA decides).
/// Accepts digits, spaces, "+", "-", "/", "(", ")"; needs 6–15 digits.
String? contactPhoneProblem(String phone) {
  final p = phone.trim();
  if (p.isEmpty) return null;
  if (!RegExp(r'^\+?[0-9 ()/-]+$').hasMatch(p)) return "contact_bad_phone";
  final digits = p.replaceAll(RegExp(r'[^0-9]'), '').length;
  if (digits < 6 || digits > 15) return "contact_bad_phone";
  return null;
}

/// i18n key of the message for a failed save, from KRÉTA's answer.
/// null = it worked.
String? contactSaveProblem(int? status, String? body) {
  if (status != null && status >= 200 && status < 300) return null;
  if (status == null) return "contact_save_network";
  final b = (body ?? "").trim();
  if (b == "permission_denied" || status == 403) return "contact_save_disabled";
  try {
    final j = jsonDecode(b);
    if (j is Map && j["ExceptionType"] == "FunkcioKikapcsolva") {
      return "contact_save_disabled";
    }
  } catch (_) {}
  return "contact_save_failed";
}
