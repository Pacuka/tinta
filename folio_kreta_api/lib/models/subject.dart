import 'package:folio/helpers/rounding_limits.dart';
import 'package:folio_kreta_api/models/teacher.dart';

import 'category.dart';

class GradeSubject {
  String id;
  Category category;
  String name;
  String? renamedTo;
  /// The subject's own rounding, null = the general setting.
  RoundingLimits? customRounding;
  /// Icon picked by the user (a key of SubjectIcon.choices), null = automatic.
  String? customIcon;
  /// Colour picked by the user (ARGB), null = no colour.
  int? customColor;
  Teacher? teacher;

  bool get isRenamed => renamedTo != null;
  bool get hasCustomRounding => customRounding != null;

  GradeSubject({
    required this.id,
    required this.category,
    required this.name,
    this.renamedTo,
    // v5
    this.customRounding,
    this.teacher,
  });

  factory GradeSubject.fromJson(Map json) {
    final id = json["Uid"] ?? "";
    return GradeSubject(
      id: id,
      category: Category.fromJson(json["Kategoria"] ?? {}),
      name: (json["Nev"] ?? "").trim(),
    );
  }

  @override
  bool operator ==(other) {
    if (other is! GradeSubject) return false;
    return id == other.id;
  }

  @override
  int get hashCode => id.hashCode;
}
