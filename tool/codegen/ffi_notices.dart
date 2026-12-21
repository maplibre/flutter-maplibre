// Collects the third-party notices of the maplibre_native_ffi release that
// maplibre_native pins, for the license page of apps. Run it after raising
// maplibre_native_ffi:
//
//   cd tool/codegen && dart run ffi_notices.dart
//
// It downloads the C library archive of every platform that maplibre_native
// runs on, reads the notices in `share/maplibre-native-c/licenses/` and
// writes them in the format of Flutter's NOTICES file: the packages, one per
// line, a blank line, the license text, and a line of 80 dashes between
// entries. Each license text appears once, with every package that uses it.
// The notices of the Windows archives that no other platform has go to a file
// of their own. Needs `tar` on the PATH.

import 'dart:io';

const _releaseUrl =
    'https://github.com/maplibre/maplibre-native-ffi/releases/download';

/// The archives of the platforms that maplibre_native runs on.
const _platforms = [
  'android-arm',
  'android-arm64',
  'android-x64',
  'ios-arm64',
  'ios-simulator-arm64',
  'macos-arm64',
  'macos-x64',
  'linux-gnu-arm64',
  'linux-gnu-x64',
  'web-wasm32-webgl',
];
const _windowsPlatforms = ['windows-arm64', 'windows-x64'];

/// The notices of the Windows archives that name software no other archive
/// ships, with the package that the license page lists them under.
const _windowsOnly = {
  'dxc-llvm.txt': 'DirectX Shader Compiler',
  'dxc-mit.txt': 'DirectX Shader Compiler',
  'dxc-ms.txt': 'DirectX Shader Compiler',
};

final _separator = '-' * 80;

Future<void> main() async {
  final version = _ffiVersion();
  final temp = Directory.systemTemp.createTempSync('ffi_notices');
  try {
    final common = _Notices();
    final windows = _Notices();
    for (final platform in [..._platforms, ..._windowsPlatforms]) {
      final licenses = await _licenses(version, platform, temp);
      for (final file in licenses.listSync().whereType<File>()) {
        final name = file.uri.pathSegments.last;
        final text = file.readAsStringSync().replaceAll('\r\n', '\n');
        switch (name) {
          // A dependency of every app already lists the LICENSE of the
          // maplibre_native_ffi package.
          case 'maplibre-native-ffi.txt':
            break;
          case 'mln-rs.md':
            common.add(const ['mln-rs'], text);
          case 'rust.md':
            _rustCrates(text, common);
          case 'rust-std.html':
            _rustStd(text, common);
          default:
            final package = _windowsOnly[name];
            if (package == null || !_windowsPlatforms.contains(platform)) {
              throw StateError('$platform has an unknown notice file $name.');
            }
            windows.add([package], text);
        }
      }
    }
    final assets = Directory.fromUri(
      Platform.script.resolve('../../packages/maplibre_native/assets/notices/'),
    )..createSync(recursive: true);
    File('${assets.path}/NOTICES').writeAsStringSync(common.format());
    File('${assets.path}/NOTICES-windows').writeAsStringSync(windows.format());
    stdout.writeln(
      'Wrote ${common.length} + ${windows.length} notices of '
      'maplibre_native_ffi $version.',
    );
  } finally {
    temp.deleteSync(recursive: true);
  }
}

/// License texts and the packages that use each.
class _Notices {
  final _packages = <String, Set<String>>{};

  int get length => _packages.length;

  void add(Iterable<String> packages, String text) {
    final normalized = _normalize(text);
    if (normalized.isEmpty) return;
    _packages.putIfAbsent(normalized, () => {}).addAll(packages);
  }

  String format() {
    final entries = [
      for (final MapEntry(key: text, value: packages) in _packages.entries)
        (packages.toList()..sort(), text),
    ]..sort((a, b) => a.$1.first.compareTo(b.$1.first));
    return [
      for (final (packages, text) in entries) '${packages.join('\n')}\n\n$text',
    ].join('\n$_separator\n');
  }
}

/// Trims each line and the text, and drops form feeds, so that the same
/// license from two crates is one entry.
String _normalize(String text) => text
    .replaceAll('\r\n', '\n')
    .replaceAll('\f', '')
    .split('\n')
    .map((line) => line.trimRight())
    .join('\n')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();

/// The sections of `rust.md`: a license name, `Used by: crate 1.0, …` and
/// the license text in a code block.
void _rustCrates(String markdown, _Notices notices) {
  final section = RegExp(
    r'^## [^\n]*\n\nUsed by: ([^\n]*)\n\n```\n(.*?)\n```$',
    multiLine: true,
    dotAll: true,
  );
  final matches = section.allMatches(markdown).toList();
  if (matches.length != '\n## '.allMatches(markdown).length) {
    throw StateError('rust.md has a section in an unknown format.');
  }
  for (final match in matches) {
    final crates = match[1]!
        .split(',')
        .map((crate) => crate.trim().split(' ').first);
    notices.add(crates, match[2]!);
  }
}

/// The copyright page of the Rust standard library: its in-tree files as one
/// entry, and the notices of each out-of-tree crate.
void _rustStd(String html, _Notices notices) {
  final inTree = html.indexOf('<h2 id="in-tree-files">');
  final outOfTree = html.indexOf('<h2 id="out-of-tree-dependencies">');
  final shortVersion = html.indexOf('<h2 id="short-version">');
  if (inTree < 0 || outOfTree < inTree || shortVersion < 0) {
    throw StateError('rust-std.html is in an unknown format.');
  }
  notices.add(const [
    'Rust standard library',
  ], _text(html.substring(shortVersion, outOfTree)));
  final crate = RegExp(r'<h3>📦 (.*?)</h3>(.*?)(?=<h3>|</body>)', dotAll: true);
  for (final match in crate.allMatches(html, outOfTree)) {
    final name = match[1]!.replaceFirst(RegExp(r'-\d[^-]*$'), '');
    final pre = RegExp(r'<pre>(.*?)</pre>', dotAll: true);
    for (final notice in pre.allMatches(match[2]!)) {
      notices.add([name], _unescape(notice[1]!));
    }
  }
}

/// The text of an HTML fragment: block elements become line breaks.
String _text(String html) => _unescape(
  html
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'<(/?p|/?h\d|/?div|li|br)\b[^>]*>'), '\n\n')
      .replaceAll(RegExp('<[^>]+>'), '')
      .split('\n')
      .map((line) => line.trim())
      .join('\n'),
);

String _unescape(String html) => html
    .replaceAllMapped(
      RegExp('&#(x?)([0-9a-fA-F]+);'),
      (m) =>
          String.fromCharCode(int.parse(m[2]!, radix: m[1]!.isEmpty ? 10 : 16)),
    )
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&amp;', '&');

/// Downloads the archive of [platform] and returns its licenses directory.
Future<Directory> _licenses(
  String version,
  String platform,
  Directory temp,
) async {
  final name = 'maplibre-native-c-$platform';
  final archive = File('${temp.path}/$name.tar.gz');
  stdout.writeln('Downloading $name.tar.gz of v$version.');
  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.parse('$_releaseUrl/v$version/$name.tar.gz'),
    );
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode} for $name.tar.gz');
    }
    await response.pipe(archive.openWrite());
  } finally {
    client.close();
  }
  final target = Directory('${temp.path}/$platform')..createSync();
  final tar = Process.runSync('tar', ['-xzf', archive.path, '-C', target.path]);
  if (tar.exitCode != 0) throw StateError('tar failed: ${tar.stderr}');
  archive.deleteSync();
  return Directory('${target.path}/$name/share/maplibre-native-c/licenses');
}

/// The exact maplibre_native_ffi version that maplibre_native depends on.
String _ffiVersion() {
  final pubspec = File.fromUri(
    Platform.script.resolve('../../packages/maplibre_native/pubspec.yaml'),
  ).readAsStringSync();
  final match = RegExp(
    r'^\s+maplibre_native_ffi:\s*(\d[^\s]*)\s*$',
    multiLine: true,
  ).firstMatch(pubspec);
  if (match == null) {
    throw StateError('maplibre_native has no exact maplibre_native_ffi pin.');
  }
  return match[1]!;
}
