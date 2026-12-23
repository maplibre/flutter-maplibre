import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/notices.dart';

final _separator = '\n${'-' * 80}\n';

void main() {
  group('notices', () {
    String read(String file) => File('assets/notices/$file').readAsStringSync();

    test('every entry names its packages and has a license text', () {
      for (final file in ['NOTICES', 'NOTICES-windows']) {
        final entries = parseNotices(read(file)).toList();
        expect(entries, isNotEmpty, reason: file);
        for (final entry in entries) {
          expect(entry.packages, everyElement(isNotEmpty), reason: file);
          expect(entry.paragraphs, isNotEmpty, reason: '${entry.packages}');
        }
      }
    });

    test('list the linked crates and the Rust standard library', () {
      final packages = {
        for (final entry in parseNotices(read('NOTICES'))) ...entry.packages,
      };
      expect(
        packages,
        containsAll(['mln-rs', 'Rust standard library', 'harfrust']),
      );
      // Proc macros only run at compile time, and clap is a tool of the
      // Rust project, not a crate that std links.
      expect(packages, isNot(anyOf(contains('syn'), contains('serde_derive'))));
      expect(packages, isNot(contains('clap')));
    });

    for (final crlf in [false, true]) {
      test(
        'add the Windows notices only on Windows${crlf ? ' (CRLF)' : ''}',
        () async {
          final bundle = _FileBundle(crlf: crlf);
          Future<Set<String>> packages({required bool windows}) async => {
            await for (final entry in noticeEntries(bundle, windows: windows))
              ...entry.packages,
          };
          expect(
            await packages(windows: false),
            allOf(
              contains('Rust standard library'),
              isNot(contains('DirectX Shader Compiler')),
            ),
          );
          expect(
            await packages(windows: true),
            contains('DirectX Shader Compiler'),
          );
        },
      );
    }

    test('read files with Windows line ends', () {
      for (final file in ['NOTICES', 'NOTICES-windows']) {
        final text = read(file);
        final crlf = text.replaceAll('\n', '\r\n');
        final entries = parseNotices(crlf).toList();
        final expected = parseNotices(text).toList();
        expect(entries.map((e) => e.packages), expected.map((e) => e.packages));
        expect(
          entries.expand((e) => e.paragraphs).map((p) => p.text),
          expected.expand((e) => e.paragraphs).map((p) => p.text),
          reason: file,
        );
      }
    });

    test('report an entry without a license text and list the rest', () {
      final errors = <FlutterErrorDetails>[];
      final onError = FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = onError);
      final entries = parseNotices(
        'mln-rs$_separator'
        'harfrust\n\nMIT License',
      ).toList();
      expect(errors.single.exception, isFormatException);
      expect(entries.map((e) => e.packages), [
        ['maplibre_native'],
        ['harfrust'],
      ]);
    });
  });
}

/// Serves the notice assets of the package from its folder.
class _FileBundle extends CachingAssetBundle {
  _FileBundle({this.crlf = false});

  /// Whether to serve the files with `\r\n` line ends.
  final bool crlf;

  @override
  Future<ByteData> load(String key) async {
    const prefix = 'packages/maplibre_native/';
    expect(key, startsWith(prefix));
    var text = File(key.substring(prefix.length)).readAsStringSync();
    if (crlf) text = text.replaceAll('\n', '\r\n');
    final bytes = utf8.encode(text);
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}
