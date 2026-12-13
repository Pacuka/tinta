// ignore_for_file: use_build_context_synchronously
import 'dart:io';

import 'package:folio/api/client.dart';
import 'package:folio/helpers/news_pick.dart';
import 'package:folio/models/news.dart';
import 'package:folio/models/settings.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

/// Tinta's own announcements (hirek.json on GitHub), shown once each.
class NewsProvider extends ChangeNotifier {
  late List<News> _news;
  late BuildContext _context;

  /// The news to pop up now, or null.
  News? pending;

  /// Kept for the navigation screen: true while [pending] waits to be shown.
  bool get show => pending != null;

  List<News> get news => _news;

  NewsProvider({
    List<News> initialNews = const [],
    required BuildContext context,
  }) {
    _news = List.from(initialNews);
    _context = context;
  }

  Future<void> restore() async {}

  Future<void> fetch() async {
    final settings = Provider.of<SettingsProvider>(_context, listen: false);
    final all = await FilcAPI.getNews();
    if (all == null) return;
    _news = all;
    final version = (await PackageInfo.fromPlatform()).version;
    final next = pickNews(
      all,
      seen: settings.seenNews.toSet(),
      platform: Platform.isIOS ? "ios" : "android",
      appVersion: version,
      now: DateTime.now(),
    );
    if (next == null) return;
    if (!settings.newsEnabled && !next.emergency) return;
    pending = next;
    notifyListeners();
  }

  /// Call when [pending] is put on screen: it won't come again.
  void lock() {
    final n = pending;
    pending = null;
    if (n != null) {
      Provider.of<SettingsProvider>(_context, listen: false)
          .update(seenNewsId: n.id);
    }
  }

  void release() {}
}
