import 'package:folio/models/news.dart';

/// Which news should pop up now: the first one that has not expired, is for
/// this platform ("all", "android" or "ios"), fits this app version (if the
/// news lists versions) and has not been shown yet.
News? pickNews(
  List<News> all, {
  required Set<String> seen,
  required String platform,
  required String appVersion,
  required DateTime now,
}) {
  for (final n in all) {
    if (n.id.isEmpty || n.title.trim().isEmpty) continue;
    if (seen.contains(n.id)) continue;
    if (!n.expireDate.isAfter(now)) continue;
    final p = n.platform.trim().toLowerCase();
    if (p.isNotEmpty && p != "all" && p != platform) continue;
    final versions = n.appVersions;
    if (versions != null &&
        versions.isNotEmpty &&
        !versions.contains(appVersion)) {
      continue;
    }
    return n;
  }
  return null;
}
