import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the style code is generated for the pinned maplibre_native_ffi', () {
    final pubspec = File('../maplibre_native/pubspec.yaml').readAsStringSync();
    final ffiVersion = RegExp(
      r'^\s+maplibre_native_ffi:\s*(\S+)\s*$',
      multiLine: true,
    ).firstMatch(pubspec)![1];
    for (final path in [
      'lib/src/style/layers/style_layers.g.dart',
      'lib/src/style/layers/style_light.g.dart',
      'lib/src/style/expressions/spec_operators.g.dart',
    ]) {
      expect(
        File(path).readAsLinesSync().first,
        contains('(maplibre_native_ffi $ffiVersion)'),
        reason:
            '$path: run `dart run style_layers.dart` in tool/codegen after '
            'raising maplibre_native_ffi',
      );
    }
  });
}
