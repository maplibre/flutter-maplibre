import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

void main() {
  tearDown(MapLibreNetwork.reset);

  group('RequestChange', () {
    test('compares by value', () {
      const a = RequestChange(url: 'https://a.org', headers: {'A': '1'});
      expect(a, const RequestChange(url: 'https://a.org', headers: {'A': '1'}));
      expect(
        a.hashCode,
        RequestChange(
          url: 'https://a.org',
          headers: Map.of({'A': '1'}),
        ).hashCode,
      );
      expect(a, isNot(const RequestChange(headers: {'A': '1'})));
      expect(a, isNot(const RequestChange(url: 'https://a.org')));
    });
  });

  group('MapLibreNetwork', () {
    test('has no transform and is online by default', () async {
      expect(MapLibreNetwork.requestTransform, isNull);
      expect(MapLibreNetwork.offline, isFalse);
      expect(
        await MapLibreNetwork.transformRequest('https://a.org', .style),
        isNull,
      );
    });

    test('transforms requests, also asynchronously', () async {
      MapLibreNetwork.requestTransform = (url, kind) async {
        await Future<void>.delayed(Duration.zero);
        return kind == .tile
            ? RequestChange(url: '$url?key=1', headers: const {'A': '1'})
            : null;
      };
      expect(
        await MapLibreNetwork.transformRequest('https://a.org/1', .tile),
        const RequestChange(url: 'https://a.org/1?key=1', headers: {'A': '1'}),
      );
      expect(
        await MapLibreNetwork.transformRequest('https://a.org/s', .style),
        isNull,
      );
    });

    test('keeps a request when the transform throws', () async {
      final errors = <FlutterErrorDetails>[];
      final onError = FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = onError);

      MapLibreNetwork.requestTransform = (url, kind) =>
          throw StateError('no request');
      expect(
        await MapLibreNetwork.transformRequest('https://a.org/s', .style),
        isNull,
      );
      expect(errors.single.exception, isStateError);
    });

    test('notifies on changes only', () {
      var changes = 0;
      void listener() => changes++;
      MapLibreNetwork.changes.addListener(listener);
      addTearDown(() => MapLibreNetwork.changes.removeListener(listener));

      RequestChange? transform(String url, MapResourceKind kind) => null;
      MapLibreNetwork.requestTransform = transform;
      MapLibreNetwork.requestTransform = transform;
      expect(changes, 1);
      MapLibreNetwork.offline = true;
      MapLibreNetwork.offline = true;
      expect(changes, 2);
      MapLibreNetwork.reset();
      expect(changes, 4);
      expect(MapLibreNetwork.offline, isFalse);
    });
  });
}
