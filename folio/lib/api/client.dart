/*
    Folio, the unofficial client for e-Kréta
    Copyright (C) 2025  Folio team

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as
    published by the Free Software Foundation, either version 3 of the
    License, or (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.
*/

import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:html/parser.dart' show parse;
import 'package:folio/models/config.dart';
import 'package:folio/models/news.dart';
import 'package:folio/models/release.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/models/shared_theme.dart';
import 'package:folio_kreta_api/models/school.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';

class FilcAPI {
  // base url
  static const baseUrl = "https://api.firka.app/api/v1";

  // unused schools list
  static const schoolList = "0.0.0.0";


  // analytics endpoint
  static const config = "$baseUrl/config/";

  // bug report endpoint, always gets sent, no matter if the user pressed the button or no
  static const reportApi = "$baseUrl/crash/legacy";

  // updates path to github
  static const releases =
      "https://api.github.com/repos/Pacuka/tinta/releases";

  // theme sharing api
  static const themeShare = "$baseUrl/theme/";
  static const themeGet = "$baseUrl/theme/";
  static const allThemes = "$themeGet/theme/";
  static const themeByID = "$themeGet/theme/";

  // i don't know why it is separated
  static const gradeColorsShare = "$baseUrl/theme/color/";
  static const gradeColorsGet = "$baseUrl/theme/color/";
  static const allGradeColors = "$gradeColorsGet/";
  static const gradeColorsByID = "$gradeColorsGet/";

  static Future<bool> checkConnectivity() async =>
      (await Connectivity().checkConnectivity())[0] != ConnectivityResult.none;

  // nem tudom nem vazar-e senkit se, de mar ertelmetlen ez
  static Future<List<School>?> getSchools() async {
    try {
      http.Response res = await http.get(Uri.parse(schoolList));

      if (res.statusCode == 200) {
        List<School> schools = (jsonDecode(res.body) as List)
            .cast<Map>()
            .map((json) => School.fromJson(json))
            .toList();
        return schools;
      } else {
        throw "HTTP ${res.statusCode}: ${res.body}";
      }
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.getSchools: $error $stacktrace");
    }
    return null;
  }

  static const _schoolSearchBase =
      "https://intezmenykereso.e-kreta.hu/instituteSelector/";

  static Future<List<School>?> searchSchoolsFromKreta(String query) async {
    if (query.length < 3) return null;
    try {
      final res = await http.get(
        Uri.parse(
            "$_schoolSearchBase${Uri.encodeComponent(query)}?showOnlyLive=true"),
      );
      if (res.statusCode == 200) {
        final body = utf8.decode(res.bodyBytes);
        final document = parse(body);
        final items = document.querySelectorAll('a.dropdown-item');
        return items
            .map((item) {
              final code = item.attributes['data-val'] ?? '';
              final text = item.text.trim();
              final nameMatch = RegExp(r'^(.+?)\s*\(').firstMatch(text);
              final name = nameMatch?.group(1)?.trim() ?? text;
              return School(instituteCode: code, name: name, city: '');
            })
            .where((s) => s.instituteCode.isNotEmpty)
            .toList();
      }
    } catch (e) {
      log("ERROR: FilcAPI.searchSchoolsFromKreta: $e");
    }
    return null;
  }

  static Future<Config?> getConfig(SettingsProvider settings) async {
    final userAgent = SettingsProvider.defaultSettings().config.userAgent;

    // Tinta: a konfigurációt azonosító nélkül kérjük le (nincs x-filc-id,
    // nincs platform-statisztika), mert a Firka szervere nem a miénk.
    Map<String, String> headers = {
      "user-agent": userAgent,
    };

    log("[CONFIG] user-agent: \"$userAgent\"");

    try {
      http.Response res = await http.get(Uri.parse(config), headers: headers);

      if (res.statusCode == 200) {
        if (kDebugMode) {
          print(jsonDecode(res.body));
        }
        return Config.fromJson(jsonDecode(res.body));
      } else if (res.statusCode == 429) {
        res = await http.get(Uri.parse(config));
        if (res.statusCode == 200) return Config.fromJson(jsonDecode(res.body));
      }
      throw "HTTP ${res.statusCode}: ${res.body}";
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.getConfig: $error $stacktrace");
    }
    return null;
  }

  /// Tinta's own announcements: a hirek.json in the Tinta repo on GitHub
  /// (never the Firka server: a third party could show any popup in the app).
  /// Test builds can point it elsewhere: --dart-define=TINTA_NEWS_URL=...
  static const tintaNews = String.fromEnvironment("TINTA_NEWS_URL",
      defaultValue:
          "https://raw.githubusercontent.com/Pacuka/tinta/main/hirek.json");

  static Future<List<News>?> getNews() async {
    try {
      http.Response res = await http
          .get(Uri.parse(tintaNews))
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        String utf8Body = utf8.decode(res.bodyBytes);
        return (jsonDecode(utf8Body) as List)
            .cast<Map>()
            .map((e) => News.fromJson(e))
            .toList();
      } else {
        throw "HTTP ${res.statusCode}: ${res.body}";
      }
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.getNews: $error $stacktrace");
    }
    return null;
  }

  static Future<List<Release>?> getReleases() async {
    try {
      http.Response res = await http.get(Uri.parse(releases));

      if (res.statusCode == 200) {
        return (jsonDecode(utf8.decode(res.bodyBytes)) as List)
            .cast<Map>()
            .map((e) => Release.fromJson(e))
            .toList();
      } else {
        throw "HTTP ${res.statusCode}: ${res.body}";
      }
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.getReleases: $error $stacktrace");
    }
    return null;
  }

  static Future<http.StreamedResponse?> downloadRelease(
      ReleaseDownload release) {
    try {
      var client = http.Client();
      var request = http.Request('GET', Uri.parse(release.url));
      return client.send(request);
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.downloadRelease: $error $stacktrace");
      return Future.value(null);
    }
  }

  static Future<void> sendReport(ErrorReport report) async {
    // Tinta: nem küldünk hibajelentést a Firka szerverére (nem a miénk).
    return;
    // ignore: dead_code
    try {
      Map body = {
        "os": report.os,
        "version": report.version,
        "error": report.error,
        "stack_trace": report.stack,
      };

      var client = http.Client();

      http.Response res = await client.post(
        Uri.parse(reportApi),
        body: body,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      );

      if (res.statusCode != 200) {
        throw "HTTP ${res.statusCode}: ${res.body}";
      }
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.sendReport: $error $stacktrace");
    }
  }

  // sharing
  static Future<int> addSharedTheme(SharedTheme theme) async {
    try {
      theme.json.remove('json');
      theme.json['is_public'] = theme.isPublic.toString();
      theme.json['background_color'] = theme.backgroundColor.toARGB32().toString();
      theme.json['panels_color'] = theme.panelsColor.toARGB32().toString();
      theme.json['accent_color'] = theme.accentColor.toARGB32().toString();
      theme.json['icon_color'] = theme.iconColor.toARGB32().toString();
      theme.json['shadow_effect'] = theme.shadowEffect.toString();

      // set theme mode or remove if unneccessary
      switch (theme.themeMode) {
        case ThemeMode.dark:
          theme.json['theme_mode'] = 'dark';
          break;
        case ThemeMode.light:
          theme.json['theme_mode'] = 'light';
          break;
        default:
          theme.json.remove('theme_mode');
          break;
      }

      // set linked grade colors
      theme.json['grade_colors_id'] = theme.gradeColors.id;

      http.Response res = await http.post(
        Uri.parse(themeShare),
        body: theme.json,
        // why tf would you urlencode a json, u want to parse it 2 times or what?
        headers: {'Content-Type': 'application/json'},
      );

      // if (res.statusCode != 201) {
      //   throw "HTTP ${res.statusCode}: ${res.body}";
      // }

      if (res.statusCode == 201) {
        log('Shared theme successfully with ID: ${theme.id}');
      }

      return res.statusCode;
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.addSharedTheme: $error $stacktrace");

      return 696;
    }
  }

  static Future<Map?> getSharedTheme(String id) async {
    try {
      http.Response res = await http.get(Uri.parse(themeByID + id));

      if (res.statusCode == 200) {
        return (jsonDecode(res.body) as Map);
      } else {
        throw "HTTP ${res.statusCode}: ${res.body}";
      }
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.getSharedTheme: $error $stacktrace");
    }
    return null;
  }

  static Future<List?> getAllSharedThemes(int count) async {
    try {
      http.Response res = await http.get(Uri.parse(allThemes));

      if (res.statusCode == 200) {
        return (jsonDecode(utf8.decode(res.bodyBytes)) as List);
      } else {
        throw "HTTP ${res.statusCode}: ${res.body}";
      }
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.getAllSharedThemes: $error $stacktrace");
      // return empty array if error
      return [];
    }
  }

  static Future<int> addSharedGradeColors(SharedGradeColors gradeColors) async {
    try {
      gradeColors.json.remove('json');
      gradeColors.json['is_public'] = gradeColors.isPublic.toString();
      gradeColors.json['five_color'] = gradeColors.fiveColor.toARGB32().toString();
      gradeColors.json['four_color'] = gradeColors.fourColor.toARGB32().toString();
      gradeColors.json['three_color'] = gradeColors.threeColor.toARGB32().toString();
      gradeColors.json['two_color'] = gradeColors.twoColor.toARGB32().toString();
      gradeColors.json['one_color'] = gradeColors.oneColor.toARGB32().toString();

      http.Response res = await http.post(
        Uri.parse(gradeColorsShare),
        body: gradeColors.json,
        headers: {'Content-Type': 'application/json'},
      );

      // if (res.statusCode != 201) {
      //   throw "HTTP ${res.statusCode}: ${res.body}";
      // }

      if (res.statusCode == 201) {
        log('Shared grade colors successfully with ID: ${gradeColors.id}');
      }

      return res.statusCode;
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.addSharedGradeColors: $error $stacktrace");

      return 696;
    }
  }

  static Future<Map?> getSharedGradeColors(String id) async {
    try {
      http.Response res = await http.get(Uri.parse(gradeColorsByID + id));

      if (res.statusCode == 200) {
        return (jsonDecode(res.body) as Map);
      } else if (res.statusCode == 404) {
        return {"public_id": ""};
      } else {
        throw "HTTP ${res.statusCode}: ${res.body}";
      }
    } catch (error, stacktrace) {
      log("ERROR: FilcAPI.getSharedGradeColors: $error $stacktrace");
    }
    return null;
  }
}

class ErrorReport {
  String stack;
  String os;
  String version;
  String error;

  ErrorReport({
    required this.stack,
    required this.os,
    required this.version,
    required this.error,
  });
}
