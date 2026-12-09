/// The parts of maplibre_native_ffi's `dart:ffi` helpers that its values
/// refer to, without `dart:ffi`.
library;

import 'package:flutter/foundation.dart' show immutable;

/// The address of a native object; on the web, a handle of `WebObject`.
@immutable
final class NativePointer {
  /// Wraps [address].
  const NativePointer(this.address);

  /// No object.
  static const nullPointer = NativePointer(0);

  /// The address, or the web object handle.
  final int address;

  /// Whether this names no object.
  bool get isNull => address == 0;

  @override
  bool operator ==(Object other) =>
      other is NativePointer && other.address == address;

  @override
  int get hashCode => address.hashCode;
}

/// A callback registration that host native code supplies; not on the web.
final class NativeRegistration {
  /// Not used on the web.
  NativeRegistration(this.callbacks, this.userData, this.releaseUserData);

  /// The function pointers.
  final List<NativePointer> callbacks;

  /// The context.
  final NativePointer userData;

  /// The context release.
  final NativePointer releaseUserData;
}

/// The native registrations by value; always empty on the web.
final nativeRegistrations = Expando<NativeRegistration>('native registration');
