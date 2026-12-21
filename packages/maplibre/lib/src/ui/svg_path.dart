import 'dart:ui';

/// Parses the data of an SVG `<path>` (its `d` attribute) into a [Path].
///
/// Supports every path command: moves, lines, cubic and quadratic curves
/// with their smooth forms, elliptical arcs and close, absolute and
/// relative.
Path parseSvgPath(String data) => _SvgPathParser(data).parse();

class _SvgPathParser {
  _SvgPathParser(this._data);

  final String _data;
  int _i = 0;
  final _path = Path();

  Offset _current = Offset.zero;
  Offset _subpathStart = Offset.zero;

  /// The second control point of the last curve, for the smooth curves.
  Offset? _lastCubic;
  Offset? _lastQuadratic;

  Path parse() {
    String? command;
    while (true) {
      _skipSeparators();
      if (_i >= _data.length) break;
      final char = _data[_i];
      if (_isCommand(char)) {
        command = char;
        _i++;
      } else if (command == null) {
        throw FormatException('Path data must start with a command', _data, _i);
      } else if (command == 'Z' || command == 'z') {
        // Close takes no numbers, so nothing would read this one.
        throw FormatException('Expected a command after a close', _data, _i);
      }
      _command(command);
      // Numbers after a move are lines.
      if (command == 'M') command = 'L';
      if (command == 'm') command = 'l';
    }
    return _path;
  }

  void _command(String command) {
    final relative = command.toLowerCase() == command;
    final origin = relative ? _current : Offset.zero;
    Offset point() => origin + Offset(_number(), _number());
    var cubic = false;
    var quadratic = false;
    switch (command.toUpperCase()) {
      case 'M':
        _current = _subpathStart = point();
        _path.moveTo(_current.dx, _current.dy);
      case 'L':
        _lineTo(point());
      case 'H':
        _lineTo(Offset(_number() + (relative ? _current.dx : 0), _current.dy));
      case 'V':
        _lineTo(Offset(_current.dx, _number() + (relative ? _current.dy : 0)));
      case 'C':
        _cubicTo(point(), point(), point());
        cubic = true;
      case 'S':
        final c1 = _reflect(_lastCubic);
        _cubicTo(c1, point(), point());
        cubic = true;
      case 'Q':
        _quadraticTo(point(), point());
        quadratic = true;
      case 'T':
        _quadraticTo(_reflect(_lastQuadratic), point());
        quadratic = true;
      case 'A':
        final radius = Radius.elliptical(_number().abs(), _number().abs());
        final rotation = _number();
        final largeArc = _flag();
        final clockwise = _flag();
        final end = point();
        _path.arcToPoint(
          end,
          radius: radius,
          rotation: rotation,
          largeArc: largeArc,
          clockwise: clockwise,
        );
        _current = end;
      case 'Z':
        _path.close();
        _current = _subpathStart;
    }
    if (!cubic) _lastCubic = null;
    if (!quadratic) _lastQuadratic = null;
  }

  void _lineTo(Offset point) {
    _path.lineTo(point.dx, point.dy);
    _current = point;
  }

  void _cubicTo(Offset c1, Offset c2, Offset end) {
    _path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
    _lastCubic = c2;
    _current = end;
  }

  void _quadraticTo(Offset control, Offset end) {
    _path.quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    _lastQuadratic = control;
    _current = end;
  }

  /// The control point of the last curve mirrored at the current point, or
  /// the current point after a command that is no such curve.
  Offset _reflect(Offset? control) =>
      control == null ? _current : _current * 2 - control;

  static bool _isCommand(String char) => 'MmLlHhVvCcSsQqTtAaZz'.contains(char);

  void _skipSeparators() {
    while (_i < _data.length && ' ,\t\n\r'.contains(_data[_i])) {
      _i++;
    }
  }

  /// An arc flag, which may be written without a separator before the next
  /// number.
  bool _flag() {
    _skipSeparators();
    if (_i >= _data.length || !'01'.contains(_data[_i])) {
      throw FormatException('Expected an arc flag', _data, _i);
    }
    return _data[_i++] == '1';
  }

  double _number() {
    _skipSeparators();
    final start = _i;
    if (_i < _data.length && '+-'.contains(_data[_i])) _i++;
    var dot = false;
    while (_i < _data.length) {
      final char = _data[_i];
      if (char == '.') {
        // A second dot starts the next number, as in "1.5.5".
        if (dot) break;
        dot = true;
      } else if (!_isDigit(char)) {
        break;
      }
      _i++;
    }
    if (_i < _data.length && 'eE'.contains(_data[_i])) {
      _i++;
      if (_i < _data.length && '+-'.contains(_data[_i])) _i++;
      while (_i < _data.length && _isDigit(_data[_i])) {
        _i++;
      }
    }
    final number = double.tryParse(_data.substring(start, _i));
    if (number == null) {
      throw FormatException('Expected a number', _data, start);
    }
    return number;
  }

  static bool _isDigit(String char) =>
      char.codeUnitAt(0) >= 0x30 && char.codeUnitAt(0) <= 0x39;
}
