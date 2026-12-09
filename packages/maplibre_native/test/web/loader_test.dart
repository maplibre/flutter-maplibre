@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/web/loader.dart';

@JS('eval')
external void _eval(String source);

void main() {
  test(
    'reports the URL that maplibre-native-ffi failed to load from',
    () async {
      _eval('''
      globalThis.flutterMapLibre = { nativeFfiBaseUrl: '/missing' };
    ''');

      await expectLater(
        loadNativeFfi(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('/missing/browser.mjs'),
          ),
        ),
      );
      // The failed load is tried again.
      await expectLater(loadNativeFfi(), throwsStateError);
      expect(isNativeFfiLoaded, isFalse);
    },
  );
}
