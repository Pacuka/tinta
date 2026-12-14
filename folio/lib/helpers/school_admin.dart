/// Small KRÉTA "ügyintézés" answers shown on the profile page: school
/// supplies package, driving licence course application, school device.
/// Parsing is forgiving: unknown or missing fields give null, never a crash.

DateTime? _date(dynamic v) =>
    v is String && v.isNotEmpty ? DateTime.tryParse(v)?.toLocal() : null;

String? _text(dynamic v) => v is String && v.trim().isNotEmpty ? v.trim() : null;

/// Sajat/Tanszercsomag (StudyKitDto).
class StudyKit {
  final bool requested;
  final DateTime? handOutFrom;
  final DateTime? handOutTo;
  final DateTime? pickedUp;

  const StudyKit(
      {required this.requested, this.handOutFrom, this.handOutTo, this.pickedUp});

  static StudyKit? fromJson(dynamic json) {
    if (json is! Map) return null;
    if (json["IsIgenyelt"] is! bool) return null;
    return StudyKit(
      requested: json["IsIgenyelt"] as bool,
      handOutFrom: _date(json["OsztasKezdete"]),
      handOutTo: _date(json["OsztasVege"]),
      pickedUp: _date(json["Atvetel"]),
    );
  }
}

/// .../jogositvany/kepzesjelentkezes (DriversLicenseRegistrationStatusDto).
/// Only the name and the approval are kept; the birth data in the answer
/// is not stored or shown.
class LicenseApplication {
  final String studentName;
  final bool approved;
  final DateTime? approvedAt;
  final String? approvedBy;

  const LicenseApplication(
      {required this.studentName,
      required this.approved,
      this.approvedAt,
      this.approvedBy});

  static LicenseApplication? fromJson(dynamic json) {
    if (json is! Map || json["id"] == null) return null;
    final name = [json["nevElotag"], json["vezetekNev"], json["utoNev"]]
        .map(_text)
        .whereType<String>()
        .join(" ");
    return LicenseApplication(
      studentName: name,
      approved: json["gondviseloJovahagyta"] == true,
      approvedAt: _date(json["gondviseloJovahagytaDatum"]),
      approvedBy: _text(json["gondviseloNev"]),
    );
  }
}

/// TargyiEszkoz/Regisztracio (TeszekRegistrationDto): null = not registered.
DateTime? deviceRegisteredAt(dynamic json) {
  if (json is! Map || json["Id"] == null) return null;
  return _date(json["RegisztracioIdopontja"]) ?? DateTime(0);
}
