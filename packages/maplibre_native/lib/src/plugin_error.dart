import 'dart:ffi';

import 'package:ffi/ffi.dart';

/// Capacity of the error messages that the plugins' C APIs write.
const _errorSize = 1024;

/// Runs a plugin call that writes an error message to the buffer it gets when
/// it [failed], and returns its result with that message.
(T, String?) _withError<T>(
  T Function(Pointer<Char> error, int size) call,
  bool Function(T result) failed,
) => using((arena) {
  final error = arena<Char>(_errorSize);
  final result = call(error, _errorSize);
  return (result, failed(result) ? error.cast<Utf8>().toDartString() : null);
});

/// Runs a plugin call that returns whether it succeeded, and throws a
/// [StateError] with its message when it didn't.
void checkPluginCall(bool Function(Pointer<Char> error, int size) call) {
  final (_, message) = _withError(call, (ok) => !ok);
  if (message != null) throw StateError(message);
}

/// Runs a plugin call that returns a value such as a texture id, or a
/// negative number when it failed, and returns the value or the call's
/// message.
(int?, String?) pluginValue(int Function(Pointer<Char> error, int size) call) {
  final (value, message) = _withError(call, (value) => value < 0);
  return message == null ? (value, null) : (null, message);
}
