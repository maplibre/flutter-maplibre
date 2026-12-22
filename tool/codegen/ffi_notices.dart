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
//
// It keeps only the notices that a shipped library needs:
// - Of the Rust crates, those that the library links. The archive's
//   `rust.md` also lists the crates that only run while it compiles: proc
//   macros and the crates that only they use. The archive's SBOM gives the
//   dependency graph, and the `Cargo.toml` of each crate on crates.io tells
//   whether it is a proc macro.
// - None for crates under licenses that ask for no notice in a binary
//   ([_noNoticeLicenses]).
// - Of the Rust standard library, its own notices and those of the crates
//   that it links ([_stdCrates]), not those of the Rust project's tools that
//   its copyright page also lists.

import 'dart:convert';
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

/// The licenses that ask for no notice when the code ships as a binary, as
/// `rust.md` names them in its headings.
const _noNoticeLicenses = ['(0BSD)', '(Zlib)', '(BSL-1.0)', '(Unlicense)'];

/// The crates.io crates that the Rust standard library links, from the
/// `[dependencies]` of `library/std/Cargo.toml` of the Rust release that
/// built the library (its version is in the archive's SBOM). Check them when
/// that version changes.
const _stdCrates = {
  'addr2line',
  'adler2',
  'cfg-if',
  'dlmalloc',
  'gimli',
  'hashbrown',
  'libc',
  'memchr',
  'miniz_oxide',
  'object',
  'rustc-demangle',
};

final _separator = '-' * 80;

/// Whether each crate version (`name@version`) is a proc macro.
final _procMacros = <String, Future<bool>>{};

Future<void> main() async {
  final version = _ffiVersion();
  final temp = Directory.systemTemp.createTempSync('ffi_notices');
  try {
    final common = _Notices();
    final windows = _Notices();
    for (final platform in [..._platforms, ..._windowsPlatforms]) {
      final licenses = await _licenses(version, platform, temp);
      final linked = await _linkedCrates(
        File('${licenses.parent.path}/sbom.cdx.json'),
      );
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
            _rustCrates(text, linked, common);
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
/// the license text in a code block. Keeps the crates in [linked]
/// (`name@version`) of the licenses that ask for a notice.
void _rustCrates(String markdown, Set<String> linked, _Notices notices) {
  final section = RegExp(
    r'^## ([^\n]*)\n\nUsed by: ([^\n]*)\n\n```\n(.*?)\n```$',
    multiLine: true,
    dotAll: true,
  );
  final matches = section.allMatches(markdown).toList();
  if (matches.length != '\n## '.allMatches(markdown).length) {
    throw StateError('rust.md has a section in an unknown format.');
  }
  for (final match in matches) {
    if (_noNoticeLicenses.any(match[1]!.endsWith)) continue;
    final crates = [
      for (final crate in match[2]!.split(','))
        if (crate.trim().split(' ') case [
          final name,
          final version,
        ] when linked.contains('$name@$version'))
          name,
    ];
    if (crates.isNotEmpty) notices.add(crates, match[3]!);
  }
}

/// The crates (`name@version`) that the library of [sbom] links: those it
/// reaches in the dependency graph without passing a proc macro, which only
/// runs while the library compiles.
Future<Set<String>> _linkedCrates(File sbom) async {
  final json = jsonDecode(sbom.readAsStringSync()) as Map<String, Object?>;
  final root =
      ((json['metadata']! as Map)['component']! as Map)['bom-ref']! as String;
  final components = {
    for (final component in json['components']! as List)
      (component as Map)['bom-ref'] as String: component,
  };
  final dependencies = {
    for (final entry in json['dependencies']! as List)
      (entry as Map)['ref'] as String: [
        for (final ref in entry['dependsOn'] as List? ?? const [])
          ref as String,
      ],
  };
  String nameOf(String ref) => components[ref]?['name'] as String? ?? ref;
  Future<bool> compileTime(String ref) async {
    // Proc macros and their helpers use proc-macro2; a crate of mln-rs isn't
    // on crates.io, so this is all that tells its derive crates apart.
    if (nameOf(ref) == 'proc-macro2' ||
        (dependencies[ref] ?? const []).any(
          (dependency) => nameOf(dependency) == 'proc-macro2',
        )) {
      return true;
    }
    final component = components[ref];
    if (component == null || !ref.startsWith('pkg:cargo/')) return false;
    final key = '${component['name']}@${component['version']}';
    return _procMacros[key] ??= _isProcMacro(
      component['name'] as String,
      component['version'] as String,
    );
  }

  final linked = <String>{};
  final queue = [root];
  while (queue.isNotEmpty) {
    for (final ref in dependencies[queue.removeLast()] ?? const <String>[]) {
      final component = components[ref];
      if (component == null) continue;
      final key = '${component['name']}@${component['version']}';
      if (linked.contains(key) || await compileTime(ref)) continue;
      linked.add(key);
      queue.add(ref);
    }
  }
  return linked;
}

/// Whether the `Cargo.toml` of the crate [name] [version] on crates.io
/// declares a proc macro.
Future<bool> _isProcMacro(String name, String version) async {
  final archive = gzip.decode(
    await _download(
      'https://static.crates.io/crates/$name/$name-$version.crate',
    ),
  );
  final manifest = '$name-$version/Cargo.toml';
  // A tar file: 512-byte headers, each followed by its file in 512-byte
  // blocks.
  for (var offset = 0; offset + 512 <= archive.length;) {
    final header = archive.sublist(offset, offset + 512);
    final path = utf8.decode(
      header.sublist(0, 100).takeWhile((b) => b != 0).toList(),
    );
    if (path.isEmpty) break;
    final size = int.parse(
      utf8
          .decode(
            header
                .sublist(124, 136)
                .takeWhile((b) => b != 0 && b != 32)
                .toList(),
          )
          .trim(),
      radix: 8,
    );
    if (path == manifest) {
      final toml = utf8.decode(
        archive.sublist(offset + 512, offset + 512 + size),
      );
      return RegExp(
        r'^proc[-_]macro\s*=\s*true',
        multiLine: true,
      ).hasMatch(toml);
    }
    offset += 512 + (size + 511) ~/ 512 * 512;
  }
  throw StateError('The crate $name $version has no Cargo.toml.');
}

/// The copyright page of the Rust standard library: its in-tree files as one
/// entry, and the notices of the out-of-tree crates that it links.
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
    if (!_stdCrates.contains(name)) continue;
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
  archive.writeAsBytesSync(
    await _download('$_releaseUrl/v$version/$name.tar.gz'),
  );
  final target = Directory('${temp.path}/$platform')..createSync();
  final tar = Process.runSync('tar', ['-xzf', archive.path, '-C', target.path]);
  if (tar.exitCode != 0) throw StateError('tar failed: ${tar.stderr}');
  archive.deleteSync();
  return Directory('${target.path}/$name/share/maplibre-native-c/licenses');
}

Future<List<int>> _download(String url) async {
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(Uri.parse(url))).close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
    }
    final bytes = <int>[];
    await response.forEach(bytes.addAll);
    return bytes;
  } finally {
    client.close();
  }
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
