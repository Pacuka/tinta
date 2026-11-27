class ReleaseDownload {
  String url;
  int size;

  ReleaseDownload({
    required this.url,
    required this.size,
  });

  factory ReleaseDownload.fromJson(Map json) {
    return ReleaseDownload(
      url: json["browser_download_url"] ?? "",
      size: json["size"] ?? 0,
    );
  }
}

/// The phone installer among a release's files: the .ipa is for iPhone and
/// tinta-wear is for the watch. [abis] is what the phone can run, best first.
ReleaseDownload? pickApk(List<ReleaseDownload> downloads,
    {List<String> abis = const ["arm64-v8a"]}) {
  final apks = downloads.where((d) {
    final url = d.url.toLowerCase();
    return url.endsWith(".apk") && !url.contains("tinta-wear");
  }).toList();
  if (apks.isEmpty) return null;
  for (final abi in abis) {
    final key = abi.startsWith("arm64") ? "arm64" : "armeabi";
    for (final apk in apks) {
      if (apk.url.toLowerCase().contains(key)) return apk;
    }
  }
  return apks.first;
}

/// The iPhone installer (Tinta.ipa) among a release's files, if any.
ReleaseDownload? pickIpa(List<ReleaseDownload> downloads) {
  for (final d in downloads) {
    if (d.url.toLowerCase().endsWith(".ipa")) return d;
  }
  return null;
}

/// The watch installer (tinta-wear) among a release's files. With the
/// watch's [abis] (best first) the matching one-ABI file is picked, which is
/// about half the size of the universal one; it matters over Bluetooth.
ReleaseDownload? pickWearApk(List<ReleaseDownload> downloads,
    {List<String> abis = const []}) {
  final apks = downloads.where((d) {
    final url = d.url.toLowerCase();
    return url.endsWith(".apk") && url.contains("tinta-wear");
  }).toList();
  if (apks.isEmpty) return null;
  for (final abi in abis) {
    for (final apk in apks) {
      if (apk.url.toLowerCase().endsWith("-${abi.toLowerCase()}.apk")) {
        return apk;
      }
    }
  }
  for (final apk in apks) {
    final url = apk.url.toLowerCase();
    if (!url.contains("-armeabi") && !url.contains("-arm64")) return apk;
  }
  return apks.first;
}

/// The newest stable release that has a watch installer and is newer than
/// [watchVersion]. Null while the watch hasn't told its version.
Release? pickWearUpdate(List<Release> releases, String? watchVersion) {
  if (watchVersion == null || watchVersion.isEmpty) return null;
  final current = Version.fromString(watchVersion);
  Release? best;
  for (final r in releases) {
    if (r.prerelease || pickWearApk(r.downloads) == null) continue;
    if (best == null || r.version.compareTo(best.version) == 1) best = r;
  }
  if (best == null || best.version.compareTo(current) != 1) return null;
  return best;
}

class Release {
  String tag;
  Version version;
  String author;
  String body;
  List<ReleaseDownload> downloads;
  bool prerelease;

  Release({
    required this.tag,
    required this.author,
    required this.body,
    required this.downloads,
    required this.prerelease,
    required this.version,
  });

  factory Release.fromJson(Map json) {
    return Release(
      tag: json["tag_name"] ?? Version.zero.toString(),
      author: json["author"] != null ? json["author"]["login"] ?? "" : "",
      body: json["body"] ?? "",
      downloads: json["assets"] != null
          ? json["assets"]
              .map((a) => ReleaseDownload.fromJson(a))
              .toList()
              .cast<ReleaseDownload>()
          : [],
      prerelease: json["prerelease"] ?? false,
      version: Version.fromString(json["tag_name"] ?? ""),
    );
  }
}

/// (stable update, pre-release preview) newer than [current]. A preview is
/// only offered when it is newer than the stable update too.
(Release?, Release?) pickUpdates(List<Release> releases, Version current) {
  Release? newest(bool pre) {
    Release? best;
    for (final r in releases.where((r) => r.prerelease == pre)) {
      if (best == null || r.version.compareTo(best.version) == 1) best = r;
    }
    return best;
  }

  Release? stable = newest(false);
  Release? preview = newest(true);
  if (stable != null && stable.version.compareTo(current) != 1) stable = null;
  if (preview != null &&
      (preview.version.compareTo(current) != 1 ||
          (stable != null && preview.version.compareTo(stable.version) != 1))) {
    preview = null;
  }
  return (stable, preview);
}

class Version {
  final int major;
  final int minor;
  final int patch;
  final String prerelease;
  final int prever;

  const Version(this.major, this.minor, this.patch,
      {this.prerelease = "", this.prever = 0});

  factory Version.fromString(String o) {
    // GitHub release tags look like "v1.2.0".
    String string = o.trim().replaceFirst(RegExp(r'^[vV]'), '');
    int x = 0, y = 0, z = 0; // major, minor, patch (1.1.1)
    String pre = ""; // prerelease string (-beta)
    int prev = 0; // prerelease version (.1)

    try {
      // cut build
      string = string.split("+")[0];

      // cut prerelease
      var p = string.split("-");
      string = p[0];
      if (p.length > 1) pre = p[1];

      // prerelease
      p = pre.split(".");

      if (p.length > 1) prev = int.tryParse(p[1]) ?? 0;

      // check for valid prerelease name
      if (p[0] != "") {
        if (prereleases.contains(p[0].toLowerCase().trim())) {
          pre = p[0];
        } else {
          throw "invalid prerelease name: ${p[0]}";
        }
      }

      // core
      p = string.split(".");
      if (p.length != 3) throw "invalid core length: ${p.length}";

      x = int.tryParse(p[0]) ?? 0;
      y = int.tryParse(p[1]) ?? 0;
      z = int.tryParse(p[2]) ?? 0;

      return Version(x, y, z, prerelease: pre, prever: prev);
    } catch (error) {
      // ignore: avoid_print
      print("WARNING: Failed to parse version ($o): $error");
      return Version.zero;
    }
  }

  @override
  bool operator ==(other) {
    if (other is! Version) return false;
    return other.major == major &&
        other.minor == minor &&
        other.patch == patch &&
        other.prei == prei &&
        other.prever == prever;
  }

  int compareTo(Version other) {
    if (other == this) return 0;

    if (major > other.major) {
      return 1;
    } else if (major == other.major) {
      if (minor > other.minor) {
        return 1;
      } else if (minor == other.minor) {
        if (patch > other.patch) {
          return 1;
        } else if (patch == other.patch) {
          if (prei > other.prei) {
            return 1;
          } else if (other.prei == prei) {
            if (prever > other.prever) {
              return 1;
            }
          }
        }
      }
    }

    return -1;
  }

  @override
  String toString() {
    String str = "$major.$minor.$patch";
    if (prerelease != "") str += "-$prerelease";
    if (prever != 0) str += ".$prever";
    return str;
  }

  int get prei {
    if (prerelease != "") return prereleases.indexOf(prerelease);
    return prereleases.length;
  }

  static const zero = Version(0, 0, 0);
  static const List<String> prereleases = [
    "dev",
    "pre",
    "alpha",
    "beta",
    "rc",
    "nightly",
    "test"
  ];

  @override
  int get hashCode => toString().hashCode;
}
