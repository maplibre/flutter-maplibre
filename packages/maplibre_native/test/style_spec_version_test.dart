import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the style code is generated for the pinned maplibre_native_ffi', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    // The same pattern as `_ffiVersion` of tool/codegen/style_layers.dart.
    final ffiVersion = RegExp(
      r'^\s+maplibre_native_ffi:\s*(\d[^\s]*)\s*$',
      multiLine: true,
    ).firstMatch(pubspec)![1];
    const style = '../maplibre_platform_interface/lib/src/style';
    for (final path in [
      '$style/layers/style_layers.g.dart',
      '$style/style_light.g.dart',
      '$style/style_sky.g.dart',
      '$style/expressions/spec_operators.g.dart',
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
