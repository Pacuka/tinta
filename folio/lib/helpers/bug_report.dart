import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:folio/helpers/token_log.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

/// "Hiba bejelentése": the phone's share sheet with a short template, the
/// app version and phone model, and the login refresh log (fingerprints
/// only, see [TokenLog]). The user picks where it goes (e-mail, Messenger,
/// Discord …); nothing is sent on its own.
String bugReportSubject(String appVersion) =>
    "Tinta hibabejelentés ($appVersion)";

String bugReportText({
  required String appVersion,
  required String build,
  required String device,
  required String os,
  required bool hasLog,
}) =>
    [
      "Mi történt? (írd le pár szóban, pl. mikor és melyik oldalon)",
      "",
      "",
      "—",
      "Tinta $appVersion ($build)",
      "$device, $os",
      if (hasLog)
        "Mellékelve: tinta-token-naplo.txt. Ebből látszik, mikor és sikeresen "
            "frissítette-e a Tinta a KRÉTA-belépést, így kideríthető, ha "
            "magától kijelentkeztet. Nincs benne jelszó, név vagy kulcs, csak "
            "időpontok és 6 jeles ujjlenyomatok.",
      "Küldd el a hello@tintaapp.hu címre, vagy írj Discordon.",
    ].join("\n");

Future<void> shareBugReport() async {
  final package = await PackageInfo.fromPlatform();
  var device = Platform.operatingSystem;
  var os = Platform.operatingSystemVersion;
  try {
    if (Platform.isAndroid) {
      final a = await DeviceInfoPlugin().androidInfo;
      device = "${a.manufacturer} ${a.model}";
      os = "Android ${a.version.release}";
    } else if (Platform.isIOS) {
      final i = await DeviceInfoPlugin().iosInfo;
      device = i.utsname.machine;
      os = "iOS ${i.systemVersion}";
    }
  } catch (_) {}
  final log = await TokenLog.file();
  final hasLog = log != null && await log.exists();
  await SharePlus.instance.share(ShareParams(
    subject: bugReportSubject(package.version),
    text: bugReportText(
        appVersion: package.version,
        build: package.buildNumber,
        device: device,
        os: os,
        hasLog: hasLog),
    files: hasLog ? [XFile(log.path, mimeType: "text/plain")] : null,
  ));
}
