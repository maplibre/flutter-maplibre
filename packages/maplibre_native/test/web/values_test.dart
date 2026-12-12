@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/web/mln/values.dart';

String _kind(JSObject union) => (union['kind']! as JSString).toDart;

void main() {
  // The kinds are the ones of the TypeScript declarations of
  // `@maplibre/native-ffi`, not the Dart class names, which add `Variant`.
  test('a union variant takes the kind of the TypeScript union', () {
    const curve = PitchLimit.curve(
      PitchLimitCurve(lowZoom: 3, highZoom: 16, highPitch: 60),
    );
    expect(_kind(encodePitchLimit(curve)), 'curve');
    expect(decodePitchLimit(encodePitchLimit(curve)), curve);
    expect(_kind(encodePitchLimit(const PitchLimit.fixed(60))), 'fixed');

    const below = BearingLimit.lockedBelow(
      BearingLimitLockedBelow(minZoom: 5.5),
    );
    expect(_kind(encodeBearingLimit(below)), 'lockedBelow');
    expect(decodeBearingLimit(encodeBearingLimit(below)), below);
  });
}
