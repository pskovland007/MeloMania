class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.tagName,
    required this.notes,
    required this.htmlUrl,
    this.androidApkUrl,
    this.windowsZipUrl,
  });

  final String version;
  final String tagName;
  final String notes;
  final String htmlUrl;
  final String? androidApkUrl;
  final String? windowsZipUrl;

  factory ReleaseInfo.fromGitHubJson(Map<String, dynamic> json) {
    final rawTag = (json['tag_name'] as String? ?? '').trim();
    final cleanVersion = _normalizeVersion(rawTag);
    final assets = (json['assets'] as List<dynamic>? ?? []);

    String? apkUrl;
    String? zipUrl;
    for (final item in assets) {
      if (item is! Map<String, dynamic>) continue;
      final name = (item['name'] as String? ?? '').toLowerCase();
      final url = item['browser_download_url'] as String?;
      if (url == null || url.isEmpty) continue;
      if (name.endsWith('.apk')) apkUrl = url;
      if (name.endsWith('-windows.zip') || name.endsWith('.zip')) {
        zipUrl ??= url;
      }
    }

    return ReleaseInfo(
      version: cleanVersion,
      tagName: rawTag,
      notes: (json['body'] as String? ?? '').trim(),
      htmlUrl: (json['html_url'] as String? ?? '').trim(),
      androidApkUrl: apkUrl,
      windowsZipUrl: zipUrl,
    );
  }

  bool isNewerThan(String currentVersion) {
    return compareSemVer(version, currentVersion) > 0;
  }

  static int compareSemVer(String a, String b) {
    final pa = _parseParts(a);
    final pb = _parseParts(b);
    final maxLen = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < maxLen; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  static String _normalizeVersion(String raw) {
    var v = raw.trim();
    if (v.startsWith('v') || v.startsWith('V')) {
      v = v.substring(1);
    }
    final plusIdx = v.indexOf('+');
    if (plusIdx != -1) v = v.substring(0, plusIdx);
    final dashIdx = v.indexOf('-');
    if (dashIdx != -1) v = v.substring(0, dashIdx);
    return v;
  }

  static List<int> _parseParts(String raw) {
    final clean = _normalizeVersion(raw);
    return clean
        .split('.')
        .map((part) => int.tryParse(part.trim()) ?? 0)
        .toList();
  }
}
