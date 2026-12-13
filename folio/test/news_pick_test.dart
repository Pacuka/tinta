import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/news_pick.dart';
import 'package:folio/models/news.dart';

News n(String id,
        {String platform = "all",
        String expire = "2027-01-31",
        List<String>? versions}) =>
    News.fromJson({
      "id": id,
      "title": "Cím $id",
      "content": "Szöveg",
      "platform": platform,
      "expire_date": expire,
      if (versions != null) "app_versions": versions,
    });

News? pick(List<News> all, {Set<String> seen = const {}, String p = "android"}) =>
    pickNews(all,
        seen: seen,
        platform: p,
        appVersion: "1.8.3",
        now: DateTime(2026, 12, 13));

void main() {
  test('first unseen news is picked', () {
    expect(pick([n("a"), n("b")], seen: {"a"})?.id, "b");
  });

  test('expired, missing date or seen news never shows', () {
    expect(pick([n("a", expire: "2026-12-01")]), isNull);
    expect(pick([n("a", expire: "")]), isNull);
    expect(pick([n("a")], seen: {"a"}), isNull);
  });

  test('platform must match', () {
    expect(pick([n("a", platform: "ios")]), isNull);
    expect(pick([n("a", platform: "ios")], p: "ios")?.id, "a");
  });

  test('version list limits who sees it', () {
    expect(pick([n("a", versions: ["1.8.2"])]), isNull);
    expect(pick([n("a", versions: ["1.8.3"])])?.id, "a");
  });
}
