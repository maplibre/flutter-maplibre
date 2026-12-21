import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/database.dart';
import 'package:maplibre_native/src/extensions.dart';
import 'package:maplibre_native/src/map_renderer.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart' as mln;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

import 'offscreen_target.dart';

/// Roboto, which comes with the Flutter SDK for widget tests.
final _roboto = Uri.file(
  '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
  'material_fonts/Roboto-Regular.ttf',
).toString();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory cache;
  setUpAll(() {
    cache = Directory.systemTemp.createTempSync('maplibre_native_test');
    // The runtime caches in the app's support directory.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => cache.path,
        );
  });
  tearDownAll(() {
    debugAssetPath = null;
    cache.deleteSync(recursive: true);
  });

  test('converts fallback fonts', () async {
    expect(const <FontFace>[].toMln(), isEmpty);
    expect(
      const [
        FontFace(url: 'https://example.com/a.ttf'),
        FontFace(
          url: 'https://example.com/b.ttf',
          unicodeRange: ['U+0900-097F'],
        ),
        FontFace.asset('fonts/My Font.ttf'),
      ].toMln(),
      '[{"url":"https://example.com/a.ttf"},'
      '{"url":"https://example.com/b.ttf","unicode-range":["U+0900-097F"]},'
      '{"url":"asset://fonts/My%20Font.ttf"}]',
    );
  });

  /// Whether a map of a style without glyphs places a label, with the
  /// fonts of [fallbackFonts] and without the system's fonts.
  Future<bool> placesLabel(List<FontFace> fallbackFonts) async {
    final idle = Completer<void>();
    final renderer = await MapRenderer.create(
      extent: const mln.LogicalExtent(width: 128, height: 64, scaleFactor: 1),
      localIdeographs: false,
      fallbackFontFaces: fallbackFonts.toMln(),
      systemFonts: false,
      setUp: (map) => map.setStyle(
        const mln.JsonDocument.text({
          'version': 8,
          'sources': {
            'point': {
              'type': 'geojson',
              'data': {
                'type': 'Point',
                'coordinates': [0, 0],
              },
            },
          },
          'layers': [
            {
              'id': 'label',
              'type': 'symbol',
              'source': 'point',
              'layout': {
                'text-field': 'Hello',
                'text-font': ['Roboto'],
              },
            },
          ],
        }),
      ),
      onEvent: (event) {
        if (event.type == mln.RuntimeEventType.mapIdle && !idle.isCompleted) {
          idle.complete();
        }
      },
      createTarget: (_) => OffscreenTarget(),
    );
    addTearDown(renderer.dispose);
    renderer.start();
    await idle.future.timeout(const Duration(seconds: 20));
    final features = await renderer.queryRenderedFeatures(
      const mln.RenderedQueryGeometry.box(
        mln.ScreenBox(max: mln.ScreenPoint(x: 128, y: 64)),
      ),
    );
    return features.isNotEmpty;
  }

  test('fallback fonts draw labels of a style without glyphs', () async {
    expect(await placesLabel([FontFace(url: _roboto)]), isTrue);
  });

  test('without fallback or system fonts, there is nothing to draw', () async {
    expect(await placesLabel(const []), isFalse);
  });

  test('asset fonts draw labels from the app assets', () async {
    // The assets of an app bundle.
    final assets = Directory('${cache.path}/flutter_assets');
    File('${assets.path}/fonts/Roboto-Regular.ttf')
      ..createSync(recursive: true)
      ..writeAsBytesSync(
        File(Uri.parse(_roboto).toFilePath()).readAsBytesSync(),
      );
    debugAssetPath = assets.path;
    expect(
      await placesLabel(const [FontFace.asset('fonts/Roboto-Regular.ttf')]),
      isTrue,
    );
  });

  test('asset fonts load from keys with spaces', () async {
    final assets = Directory('${cache.path}/spaced_assets');
    File('${assets.path}/my fonts/My Roboto.ttf')
      ..createSync(recursive: true)
      ..writeAsBytesSync(
        File(Uri.parse(_roboto).toFilePath()).readAsBytesSync(),
      );
    debugAssetPath = assets.path;
    expect(
      await placesLabel(const [FontFace.asset('my fonts/My Roboto.ttf')]),
      isTrue,
    );
  });

  test('a unicode range takes CSS comma lists', () async {
    final json = [
      const FontFace(
        url: 'https://example.com/a.ttf',
        unicodeRange: ['U+0000-00FF, U+0900-097F', 'U+09??'],
      ),
    ].toMln();
    expect(jsonDecode(json), [
      {
        'url': 'https://example.com/a.ttf',
        'unicode-range': ['U+0000-00FF', 'U+0900-097F', 'U+09??'],
      },
    ]);
  });

  test('a unicode range that is no range throws', () async {
    expect(
      () => [
        const FontFace(url: 'https://example.com/a.ttf', unicodeRange: ['abc']),
      ].toMln(),
      throwsArgumentError,
    );
  });
}
