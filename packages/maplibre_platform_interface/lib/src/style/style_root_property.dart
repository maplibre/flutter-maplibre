part of 'layers/style_layer.dart';

/// What a root property of the style such as [StyleLight] or [StyleSky]
/// keeps: its JSON, and the map it sends changes to. The typed properties are
/// generated from the style spec.
abstract class _StyleRootProperty with _JsonProperties {
  _StyleRootProperty._(this._backend, this._name);

  final StyleBackend _backend;

  /// The name of the root property, such as `light`.
  final String _name;

  /// The JSON of the root property, with the changes made since it loaded.
  final _json = <String, Object?>{};

  /// The keys that the map may hold a value of: those of the loaded JSON and
  /// those set since.
  final _mapKeys = <String>{};

  var _replaced = false;
  var _warnedReplaced = false;

  /// The JSON defaults of the properties of the style spec.
  Map<String, Object?> get _defaults;

  /// Reads the root property from its member of the style JSON, such as
  /// `light`. Platforms call it when the style loads.
  void load(Object? json) {
    _json.clear();
    if (json is Map<String, Object?>) _json.addAll(json);
    _mapKeys
      ..clear()
      ..addAll(_json.keys);
  }

  /// Detaches the root property, when a new style is set on the map.
  /// Platforms call it. Its setters then only change the object.
  void markReplaced() => _replaced = true;

  /// The root property as its JSON in a style.
  Map<String, Object?> toJson() => {..._json};

  @override
  Object? _read(String name) => _json[name];

  @override
  void _write(String name, Object? value) {
    if (value == null) {
      _json.remove(name);
    } else {
      _json[name] = value;
    }
    if (_replaced) {
      if (!_warnedReplaced && kDebugMode) {
        debugPrint(
          'maplibre: the style was replaced, so changing its $_name no '
          'longer updates the map.',
        );
      }
      _warnedReplaced = true;
      return;
    }
    _mapKeys.add(name);
    // The map takes the whole root property at once. A removed key goes back
    // to its default explicitly: the spec default for a value, an empty
    // transition for the style's default transition.
    _backend.setRootProperty(_name, {
      for (final key in _mapKeys) key: ?(_json[key] ?? _resetValue(key)),
    });
  }

  Object? _resetValue(String key) =>
      key.endsWith('-transition') ? const <String, Object?>{} : _defaults[key];
}
