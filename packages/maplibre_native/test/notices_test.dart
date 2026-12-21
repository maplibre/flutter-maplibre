import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/notices.dart';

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

    test('add the Windows notices only on Windows', () async {
      final bundle = _FileBundle();
      Future<Set<String>> packages({required bool windows}) async => {
        await for (final entry in noticeEntries(bundle, windows: windows))
          ...entry.packages,
      };
      expect(
        await packages(windows: false),
        isNot(contains('DirectX Shader Compiler')),
      );
      expect(
        await packages(windows: true),
        contains('DirectX Shader Compiler'),
      );
    });

    test('reject an entry without a license text', () {
      expect(() => parseNotices('mln-rs').toList(), throwsFormatException);
    });
  });
}

/// Serves the notice assets of the package from its folder.
class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    const prefix = 'packages/maplibre_native/';
    expect(key, startsWith(prefix));
    final bytes = File(key.substring(prefix.length)).readAsBytesSync();
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}
