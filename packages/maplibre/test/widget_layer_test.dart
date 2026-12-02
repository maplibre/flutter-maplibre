import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'shared/mocks.dart';
import 'shared/ui_app.dart';

/// A camera over a flat map around (0, 0): degrees as pixels, turned by
/// [bearing], squashed by [pitch] and then turned by [roll] on the screen,
/// all in degrees. [mirrored] draws the ground as the far side of a globe.
Offset Function(Geographic) _projection({
  double bearing = 0,
  double pitch = 0,
  double roll = 0,
  bool mirrored = false,
}) => (point) {
  var x = point.lon * (mirrored ? -1 : 1);
  var y = -point.lat;
  final b = -bearing * pi / 180;
  (x, y) = (x * cos(b) - y * sin(b), x * sin(b) + y * cos(b));
  y *= cos(pitch * pi / 180);
  final r = roll * pi / 180;
  (x, y) = (x * cos(r) - y * sin(r), x * sin(r) + y * cos(r));
  return Offset(200 + x, 300 + y);
};

void main() {
  setUpAll(() => registerFallbackValue(<Geographic>[]));

  /// Pumps a [WidgetLayer] with [markers] over a map that projects with
  /// [projection].
  Future<void> pumpLayer(
    WidgetTester tester,
    List<Marker> markers, {
    Offset Function(Geographic)? projection,
  }) async {
    const camera = CameraPosition(
      center: Geographic(lon: 0, lat: 0),
      zoom: 0,
      bearing: 0,
      pitch: 0,
    );
    final controller = MockMapController();
    when(controller.getCamera).thenReturn(camera);
    when(() => controller.toScreenLocations(any())).thenAnswer(
      (invocation) =>
          (invocation.positionalArguments.single as List<Geographic>)
              .map(projection ?? _projection())
              .toList(),
    );
    await tester.pumpWidget(
      App(
        camera: camera,
        controller: controller,
        children: [WidgetLayer(markers: markers)],
      ),
    );
  }

  Marker marker({bool flat = false, bool rotate = false}) => Marker(
    point: const Geographic(lon: 0, lat: 0),
    size: const Size.square(50),
    alignment: Alignment.bottomCenter,
    flat: flat,
    rotate: rotate,
    child: const SizedBox.square(dimension: 50),
  );

  /// The transform of the only marker, in the screen's plane: where the
  /// marker's right and down point.
  (Offset, Offset) transform(WidgetTester tester) {
    final matrix = tester
        .widget<Transform>(
          find.descendant(
            of: find.byType(WidgetLayer),
            matching: find.byType(Transform),
          ),
        )
        .transform;
    return (
      Offset(matrix.entry(0, 0), matrix.entry(1, 0)),
      Offset(matrix.entry(0, 1), matrix.entry(1, 1)),
    );
  }

  Matcher offsetCloseTo(Offset expected) => isA<Offset>()
      .having((o) => o.dx, 'dx', closeTo(expected.dx, 1e-6))
      .having((o) => o.dy, 'dy', closeTo(expected.dy, 1e-6));

  group('WidgetLayer', () {
    testWidgets('places markers at their locations', (tester) async {
      const size = 50.0;
      final markers = [
        for (final lon in [1.0, 2.0, 3.0])
          Marker(
            point: Geographic(lon: lon, lat: 1),
            size: const Size.square(size),
            alignment: Alignment.topLeft,
            child: const Icon(Icons.circle, size: size),
          ),
      ];
      await pumpLayer(tester, markers);

      final positioned = tester
          .widgetList<Positioned>(
            find.descendant(
              of: find.byType(WidgetLayer),
              matching: find.byType(Positioned),
            ),
          )
          .toList();
      expect(positioned, hasLength(3));
      for (final (i, p) in positioned.indexed) {
        expect(p.left, closeTo(201.0 + i, 1e-6));
        expect(p.top, closeTo(299, 1e-6));
        expect(p.width, size);
        expect(p.height, size);
      }
      expect(tester.getSize(find.byType(Icon).first), const Size.square(50));
    });

    testWidgets('keeps an upright marker upright', (tester) async {
      await pumpLayer(tester, [
        marker(),
      ], projection: _projection(bearing: 40, pitch: 50, roll: 20));
      final (right, down) = transform(tester);
      expect(right, offsetCloseTo(const Offset(1, 0)));
      expect(down, offsetCloseTo(const Offset(0, 1)));
    });

    testWidgets('turns a rotating marker towards north', (tester) async {
      await pumpLayer(tester, [
        marker(rotate: true),
      ], projection: _projection(bearing: 90));
      final (right, down) = transform(tester);
      expect(right, offsetCloseTo(const Offset(0, -1)));
      expect(down, offsetCloseTo(const Offset(1, 0)));
    });

    testWidgets('turns a rotating marker with the roll', (tester) async {
      await pumpLayer(tester, [
        marker(rotate: true),
      ], projection: _projection(roll: 30));
      final (right, down) = transform(tester);
      expect(right, offsetCloseTo(Offset(cos(pi / 6), sin(pi / 6))));
      expect(down, offsetCloseTo(Offset(-sin(pi / 6), cos(pi / 6))));
    });

    testWidgets('lays a flat marker on the tilted ground', (tester) async {
      await pumpLayer(tester, [
        marker(flat: true, rotate: true),
      ], projection: _projection(bearing: 30, pitch: 60));
      // As the map draws its ground: turned by the bearing, then squashed.
      final expected = Matrix4.identity()
        ..rotateX(60 * pi / 180)
        ..rotateZ(-30 * pi / 180);
      final (right, down) = transform(tester);
      expect(
        right,
        offsetCloseTo(Offset(expected.entry(0, 0), expected.entry(1, 0))),
      );
      expect(
        down,
        offsetCloseTo(Offset(expected.entry(0, 1), expected.entry(1, 1))),
      );
    });

    testWidgets('keeps the top of a flat marker towards the top of the '
        'screen', (tester) async {
      await pumpLayer(tester, [
        marker(flat: true),
      ], projection: _projection(bearing: 30, pitch: 60, roll: 20));
      final (right, down) = transform(tester);
      // Its top shows straight up, foreshortened by the pitch, and its right
      // keeps its length along the ground.
      expect(down.dx, closeTo(0, 1e-6));
      expect(down.dy, greaterThan(0));
      expect(down.dy, lessThan(1));
      expect(right.distance, lessThanOrEqualTo(1 + 1e-6));
      expect(right.dx, greaterThan(0));
    });

    testWidgets('shows a marker at a pole', (tester) async {
      await pumpLayer(tester, [
        const Marker(
          point: Geographic(lon: 0, lat: 90),
          size: Size.square(50),
          flat: true,
          child: SizedBox.square(dimension: 50),
        ),
      ]);
      final offstage = tester.widget<Offstage>(
        find.descendant(
          of: find.byType(WidgetLayer),
          matching: find.byType(Offstage),
        ),
      );
      expect(offstage.offstage, isFalse);
    });

    testWidgets('hides a marker on the far side of a globe', (tester) async {
      await pumpLayer(tester, [
        marker(),
        marker(flat: true, rotate: true),
      ], projection: _projection(mirrored: true));
      final offstage = tester.widgetList<Offstage>(
        find.descendant(
          of: find.byType(WidgetLayer),
          matching: find.byType(Offstage),
        ),
      );
      expect(offstage.map((o) => o.offstage), [true, true]);
    });
  });
}
