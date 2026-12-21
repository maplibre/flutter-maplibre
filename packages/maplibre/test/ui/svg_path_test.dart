import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/src/ui/svg_path.dart';

void main() {
  group('parseSvgPath', () {
    test('draws absolute and relative lines', () {
      final path = parseSvgPath('M10 10h20v10H10zm5 2l2 2 2-2');
      expect(path.getBounds(), const Rect.fromLTRB(10, 10, 30, 20));
      expect(path.contains(const Offset(20, 15)), isTrue);
    });

    test('reads numbers without separators', () {
      // "1.5.5" are the numbers 1.5 and .5, "-1-1" are -1 and -1.
      final path = parseSvgPath('M0 0l1.5.5-1-1L-.5-1e1');
      expect(path.getBounds(), const Rect.fromLTRB(-0.5, -10, 1.5, 0.5));
    });

    test('draws curves and their smooth forms', () {
      // The bounds hold the control points: the smooth curve mirrors the
      // last one at (10, 0), above the line.
      final cubic = parseSvgPath('M0 0C0 10 10 10 10 0s10-10 10 0');
      expect(cubic.getBounds(), const Rect.fromLTRB(0, -10, 20, 10));

      final quadratic = parseSvgPath('M0 0q5 10 10 0t10 0');
      expect(quadratic.getBounds(), const Rect.fromLTRB(0, -10, 20, 10));
    });

    test('draws arcs with flags written without separators', () {
      // A half circle of radius 5 from (0, 0) to (10, 0), below the line.
      final path = parseSvgPath('M0 0a5 5 0 0010 0');
      final bounds = path.getBounds();
      expect(bounds.left, closeTo(0, .01));
      expect(bounds.right, closeTo(10, .01));
      expect(bounds.top, closeTo(0, .01));
      expect(bounds.bottom, closeTo(5, .01));
    });

    test('rejects data without a command', () {
      expect(() => parseSvgPath('10 10'), throwsFormatException);
      expect(() => parseSvgPath('M0 0Z5 5'), throwsFormatException);
    });
  });
}
