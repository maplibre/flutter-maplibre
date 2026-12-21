import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/asset_key.dart';

String _resolve(String url) => url.startsWith(assetScheme)
    ? 'R(${url.substring(assetScheme.length)})'
    : url;

void main() {
  test('reads the asset key of an asset URL', () {
    expect(assetKeyOf('asset://images/a%20b.png?x=1#y'), 'images/a b.png');
    expect(assetKeyOf('asset:///images/a.png'), 'images/a.png');
    expect(assetKeyOf('https://example.com/a.png'), isNull);
    expect(assetUrlOf('fonts/My Font.ttf'), 'asset://fonts/My%20Font.ttf');
  });

  test('resolves only the URLs of a style', () {
    final coordinates = [
      [1, 2],
    ];
    final style =
        mapStyleUrls({
              'version': 8,
              'name': 'asset://not-a-url',
              'sprite': 'asset://sprites/s',
              'glyphs': 'asset://fonts/{fontstack}/{range}.pbf',
              'font-faces': {
                'Roboto': [
                  {'url': 'asset://fonts/Roboto.ttf'},
                ],
              },
              'sources': {
                'tiles': {
                  'type': 'vector',
                  'tiles': ['asset://tiles/{z}/{x}/{y}.pbf'],
                },
                'tilejson': {'type': 'vector', 'url': 'asset://tiles.json'},
                'geojson': {'type': 'geojson', 'data': 'asset://a.geojson'},
                'inline': {
                  'type': 'geojson',
                  'data': {
                    'type': 'LineString',
                    'coordinates': coordinates,
                    'name': 'asset://kept',
                  },
                },
                'image': {
                  'type': 'image',
                  'url': 'asset://a.png',
                  'coordinates': coordinates,
                },
              },
              'layers': [
                {'id': 'asset://kept'},
              ],
            }, _resolve)!
            as Map<String, Object?>;
    expect(style['name'], 'asset://not-a-url');
    expect(style['sprite'], 'R(sprites/s)');
    expect(style['glyphs'], 'R(fonts/{fontstack}/{range}.pbf)');
    expect(style['font-faces'], {
      'Roboto': [
        {'url': 'R(fonts/Roboto.ttf)'},
      ],
    });
    final sources = style['sources']! as Map<String, Object?>;
    expect((sources['tiles']! as Map)['tiles'], ['R(tiles/{z}/{x}/{y}.pbf)']);
    expect((sources['tilejson']! as Map)['url'], 'R(tiles.json)');
    expect((sources['geojson']! as Map)['data'], 'R(a.geojson)');
    // Inline data stays the same object.
    final inline = (sources['inline']! as Map)['data']! as Map;
    expect(inline['name'], 'asset://kept');
    expect(inline['coordinates'], same(coordinates));
    expect((sources['image']! as Map)['url'], 'R(a.png)');
    expect(style['layers'], [
      {'id': 'asset://kept'},
    ]);
  });

  test('resolves sprites of a list and leaves no style alone', () {
    final style =
        mapStyleUrls({
              'sprite': [
                {'id': 'a', 'url': 'asset://a'},
                {'id': 'b', 'url': 'https://b'},
              ],
            }, _resolve)!
            as Map<String, Object?>;
    expect(style['sprite'], [
      {'id': 'a', 'url': 'R(a)'},
      {'id': 'b', 'url': 'https://b'},
    ]);
    expect(mapStyleUrls([1], _resolve), [1]);
  });

  test('resolves the URLs of a source', () {
    expect(
      mapSourceUrls({
        'type': 'image',
        'urls': ['asset://a.mp4', 'https://b.mp4'],
      }, _resolve),
      {
        'type': 'image',
        'urls': ['R(a.mp4)', 'https://b.mp4'],
      },
    );
  });
}
