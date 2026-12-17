import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../shared/mocks.dart';
import '../shared/ui_app.dart';

CameraPosition _camera({
  double bearing = 0,
  double pitch = 0,
  double roll = 0,
}) => CameraPosition(
  center: const Geographic(lon: 0, lat: 0),
  zoom: 3,
  bearing: bearing,
  pitch: pitch,
  roll: roll,
);

void main() {
  setUpAll(() {
    registerFallbackValue(const CameraUpdate.position());
    registerFallbackValue(const CameraAnimation.ease());
  });

  group('MapCompass', () {
    late MockMapController controller;

    setUp(() {
      controller = MockMapController();
      when(
        () =>
            controller.animateCamera(any(), animation: any(named: 'animation')),
      ).thenAnswer((_) async => CameraAnimationResult.completed);
    });

    Future<void> pump(
      WidgetTester tester,
      CameraPosition camera,
      MapCompass compass, {
      MapOptions? options,
    }) async {
      when(controller.getCamera).thenReturn(camera);
      when(() => controller.options).thenReturn(options ?? const MapOptions());
      await tester.pumpWidget(
        App(camera: camera, controller: controller, children: [compass]),
      );
    }

    double angleOf(WidgetTester tester) {
      final transform = tester.widget<Transform>(
        find.descendant(
          of: find.byType(MapCompass),
          matching: find.byType(Transform),
        ),
      );
      final m = transform.transform;
      return atan2(m.entry(1, 0), m.entry(0, 0)) * 180 / pi;
    }

    testWidgets('points north against the bearing', (tester) async {
      await pump(tester, _camera(bearing: 30), const MapCompass());
      expect(angleOf(tester), closeTo(-30, 1e-6));
    });

    testWidgets('adds its rotation offset', (tester) async {
      await pump(
        tester,
        _camera(bearing: 30),
        const MapCompass(rotationOffset: 45),
      );
      expect(angleOf(tester), closeTo(15, 1e-6));
    });

    testWidgets('points where the map says north is', (tester) async {
      // A roll of 15 degrees turns north further than the bearing alone.
      when(controller.getNorthDirection).thenReturn(-50);
      await pump(tester, _camera(bearing: 35), const MapCompass());
      expect(angleOf(tester), closeTo(-50, 1e-6));
    });

    testWidgets('turns by the bearing and roll where the map draws no north', (
      tester,
    ) async {
      await pump(tester, _camera(bearing: 30, roll: 15), const MapCompass());
      expect(angleOf(tester), closeTo(-45, 1e-6));
    });

    testWidgets('turns by the north orientation where the map draws no '
        'north', (tester) async {
      await pump(
        tester,
        _camera(bearing: 30),
        const MapCompass(),
        options: const MapOptions(northOrientation: NorthOrientation.right),
      );
      expect(angleOf(tester), closeTo(60, 1e-6));
    });

    testWidgets('hides while north points up', (tester) async {
      when(controller.getNorthDirection).thenReturn(0);
      await pump(
        tester,
        _camera(bearing: 30),
        const MapCompass(hideIfRotatedNorth: true),
      );
      expect(
        find.descendant(
          of: find.byType(MapCompass),
          matching: find.byType(Transform),
        ),
        findsNothing,
      );
    });

    testWidgets('can be activated with the keyboard', (tester) async {
      var pressed = 0;
      await pump(
        tester,
        _camera(bearing: 100, pitch: 30),
        MapCompass(onPressed: () => pressed++),
      );
      Focus.of(
        tester.element(
          find.descendant(
            of: find.byType(MapCompass),
            matching: find.byType(GestureDetector),
          ),
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(pressed, 1);
    });

    testWidgets('turns the map north when tapped', (tester) async {
      var pressed = 0;
      await pump(
        tester,
        _camera(bearing: 100, pitch: 30),
        MapCompass(onPressed: () => pressed++),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(MapCompass),
          matching: find.byType(GestureDetector),
        ),
      );
      verify(
        () => controller.animateCamera(
          const CameraUpdate.position(bearing: 0, roll: 0),
          animation: const CameraAnimation.ease(
            duration: Duration(milliseconds: 200),
          ),
        ),
      ).called(1);
      expect(pressed, 1);
    });

    testWidgets('can reset the pitch instead of the bearing', (tester) async {
      await pump(
        tester,
        _camera(bearing: 100, pitch: 30),
        const MapCompass(
          rotateNorthOnPressed: false,
          removePinchOnPressed: true,
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(MapCompass),
          matching: find.byType(GestureDetector),
        ),
      );
      verify(
        () => controller.animateCamera(
          const CameraUpdate.position(pitch: 0),
          animation: any(named: 'animation'),
        ),
      ).called(1);
    });

    testWidgets('only calls back when it moves nothing', (tester) async {
      var pressed = 0;
      await pump(
        tester,
        _camera(bearing: 100),
        MapCompass(rotateNorthOnPressed: false, onPressed: () => pressed++),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(MapCompass),
          matching: find.byType(GestureDetector),
        ),
      );
      verifyNever(
        () =>
            controller.animateCamera(any(), animation: any(named: 'animation')),
      );
      expect(pressed, 1);
    });

    testWidgets('can hide while the map points north', (tester) async {
      const compass = MapCompass(hideIfRotatedNorth: true);
      await pump(tester, _camera(), compass);
      expect(
        find.descendant(
          of: find.byType(MapCompass),
          matching: find.byType(GestureDetector),
        ),
        findsNothing,
      );
      await pump(tester, _camera(bearing: 1), compass);
      expect(
        find.descendant(
          of: find.byType(MapCompass),
          matching: find.byType(GestureDetector),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows a custom child', (tester) async {
      await pump(
        tester,
        _camera(),
        const MapCompass(alignment: Alignment.topLeft, child: Text('N')),
      );
      expect(find.text('N'), findsOneWidget);
    });

    testWidgets('shows nothing outside of a map', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: MapCompass()));
      expect(
        find.descendant(
          of: find.byType(MapCompass),
          matching: find.byType(GestureDetector),
        ),
        findsNothing,
      );
    });
  });
}
