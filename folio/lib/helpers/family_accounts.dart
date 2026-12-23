import 'package:folio/models/user.dart';

// Families with several logins: both parents of one child on the same
// phone, or one child in two schools (e.g. a school and a music school).

/// Two logins with the same key show the same child's data.
String childKey(User u) {
  final b = u.student.birth;
  return "${u.instituteCode}|${u.name.trim().toLowerCase()}"
      "|${b.year}-${b.month}-${b.day}";
}

bool sameChild(User a, User b) => childKey(a) == childKey(b);

/// One login per child: the selected one if it is among them, else the first.
List<User> onePerChild(Iterable<User> accounts, {String? selectedId}) {
  final byChild = <String, User>{};
  for (final u in accounts) {
    final key = childKey(u);
    if (!byChild.containsKey(key) || u.id == selectedId) byChild[key] = u;
  }
  return byChild.values.toList();
}

/// The login whose turn it is to notify about this child's grades, homework
/// and so on, so that two parents on one phone get each only once.
bool speaksForChild(User u, Iterable<User> all, {String? selectedId}) {
  final same = all.where((o) => sameChild(o, u)).toList()
    ..sort((a, b) => a.id.compareTo(b.id));
  if (same.isEmpty) return true;
  final selected = same.where((o) => o.id == selectedId);
  return (selected.isEmpty ? same.first : selected.first).id == u.id;
}

/// What tells [u] apart from another login shown under the same name: the
/// school, the parent's first name, or both. Null when nothing needs it.
String? accountHint(User u, Iterable<User> all) {
  final same = all.where((o) =>
      o.id != u.id &&
      !o.isDemo &&
      o.name.trim().toLowerCase() == u.name.trim().toLowerCase());
  final school = u.student.school.name.trim();
  final parent = u.role == Role.parent ? u.parentFirstName.trim() : "";
  final parts = [
    if (school.isNotEmpty && same.any((o) => o.instituteCode != u.instituteCode))
      school,
    if (parent.isNotEmpty && same.any((o) => sameChild(o, u))) parent,
  ];
  return parts.isEmpty ? null : parts.join(", ");
}

/// [name] with the hint, when there is one: "Bence (Éva)".
String withHint(String name, User u, Iterable<User> all) {
  final hint = accountHint(u, all);
  return hint == null ? name : "$name ($hint)";
}
