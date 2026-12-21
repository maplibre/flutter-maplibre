import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre/src/ui/map_pointer_pin.dart';
import 'package:mocktail/mocktail.dart';

import '../shared/mocks.dart';
import '../shared/ui_app.dart';

const _camera = CameraPosition(
  center: Geographic(lon: 0, lat: 0),
  zoom: 3,
  bearing: 0,
  pitch: 0,
);
const _target = Geographic(lon: 10, lat: 10);

void main() {
  setUpAll(() {
    registerFallbackValue(const Geographic(lon: 0, lat: 0));
    registerFallbackValue(const CameraUpdate.position());
    registerFallbackValue(const CameraAnimation.ease());
  });

  group('pointerPinPlacement', () {
    const area = Rect.fromLTRB(0, 0, 400, 200);

    test('is null while the target is in the area', () {
      expect(
        pointerPinPlacement(
          area: area,
          target: const Offset(390, 10),
          occluded: false,
          extent: 30,
        ),
        isNull,
      );
    });

    test('goes to the edge towards the target', () {
      // Right of the area, level with its middle.
      final (right, rightAngle) = pointerPinPlacement(
        area: area,
        target: const Offset(1000, 100),
        occluded: false,
        extent: 30,
      )!;
      expect(right, const Offset(370, 100));
      expect(rightAngle, 0);

      // Above the area: the top edge comes first.
      final (top, topAngle) = pointerPinPlacement(
        area: area,
        target: const Offset(300, -100),
        occluded: false,
        extent: 30,
      )!;
      expect(top.dy, 30);
      expect(top.dx, closeTo(200 + 100 * 70 / 200, 1e-9));
      expect(topAngle, closeTo(atan2(-200, 100), 1e-9));
    });

    test('shows a target on the far side of a globe', () {
      final (pin, angle) = pointerPinPlacement(
        area: area,
        target: const Offset(200, 150),
        occluded: true,
        extent: 30,
      )!;
      expect(pin, const Offset(200, 170));
      expect(angle, pi / 2);
    });

    test('points down without a screen location', () {
      final (pin, angle) = pointerPinPlacement(
        area: area,
        target: const Offset(double.nan, double.nan),
        occluded: false,
        extent: 30,
      )!;
      expect(pin, const Offset(200, 170));
      expect(angle, pi / 2);
    });
  });

  group('MapPointerPin', () {
    late MockMapController controller;

    setUp(() {
      controller = MockMapController();
      when(controller.getCamera).thenReturn(_camera);
      when(() => controller.isOccluded(any())).thenReturn(false);
      when(() => controller.options).thenReturn(const MapOptions());
      when(
        () =>
            controller.animateCamera(any(), animation: any(named: 'animation')),
      ).thenAnswer((_) async => CameraAnimationResult.completed);
    });

    Future<void> pump(WidgetTester tester, MapPointerPin pin) async {
      tester.view.physicalSize = const Size(400, 300);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        App(camera: _camera, controller: controller, children: [pin]),
      );
    }

    testWidgets('hides while the position is on screen', (tester) async {
      when(() => controller.toScreenLocation(_target))
          .thenReturn(const Offset(200, 150));
      await pump(tester, const MapPointerPin(position: _target));
      expect(find.bySemanticsLabel('Show the position'), findsNothing);
    });

    testWidgets('leaves out MapOptions.padding', (tester) async {
      // Behind a bottom sheet of 100 px.
      when(() => controller.toScreenLocation(_target))
          .thenReturn(const Offset(200, 250));
      when(() => controller.options)
          .thenReturn(const MapOptions(padding: EdgeInsets.only(bottom: 100)));
      await pump(tester, const MapPointerPin(position: _target));
      final pin = find.bySemanticsLabel('Show the position');
      expect(pin, findsOneWidget);
      // At the bottom of the visible part, 10 px padding and the tip inside.
      expect(tester.getCenter(pin), const Offset(200, 160));
    });

    testWidgets('moves the camera to the position when pressed', (
      tester,
    ) async {
      when(() => controller.toScreenLocation(_target))
          .thenReturn(const Offset(1000, 150));
      await pump(tester, const MapPointerPin(position: _target));
      final pin = find.bySemanticsLabel('Show the position');
      expect(pin, findsOneWidget);
      // At the right edge, 10 px padding and the tip inside the map.
      expect(tester.getCenter(pin), const Offset(360, 150));

      await tester.tap(pin);
      final update =
          verify(
                () => controller.animateCamera(
                  captureAny(),
                  animation: any(named: 'animation'),
                ),
              ).captured.single
              as CameraUpdatePosition;
      expect(update.center, _target);
    });

    testWidgets('calls onPressed instead', (tester) async {
      when(() => controller.toScreenLocation(_target))
          .thenReturn(const Offset(-100, 150));
      var pressed = 0;
      await pump(
        tester,
        MapPointerPin(
          position: _target,
          label: 'Home',
          onPressed: () => pressed++,
          child: const SizedBox.square(key: Key('icon'), dimension: 10),
        ),
      );
      expect(find.byKey(const Key('icon')), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Home'));
      expect(pressed, 1);
      verifyNever(
        () =>
            controller.animateCamera(any(), animation: any(named: 'animation')),
      );
    });
  });
}
