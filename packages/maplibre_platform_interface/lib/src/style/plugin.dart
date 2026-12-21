import 'package:flutter/foundation.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// Reads a style layer of a type that a [MapLibrePlugin] adds from its JSON.
///
/// {@category Style}
/// {@subCategory Plugins}
typedef PluginLayerFactory = PluginStyleLayer Function(
  Map<String, Object?> json,
);

/// An engine plugin: compiled code that the map engine loads before the
/// first map starts, and calls directly on its own threads afterwards.
///
/// A plugin adds layer types, expression functions, projections or source
/// types to every map. It is a native library, which a plugin package builds
/// and bundles with a Dart build hook. Add it with
/// [MapLibreRegistry.addPlugin] before the first map starts, for example in
/// `main`:
///
/// ```dart
/// void main() {
///   MapLibreRegistry.addPlugin(const DebugOverlaysPlugin());
///   runApp(const MyApp());
/// }
/// ```
///
/// A plugin registers what it adds in one or both of two ways:
///
/// - [entryPoint]: a plugin module, written with the plugin SDK of mln-rs,
///   the engine of every platform. It adds layer types, expression
///   functions and projections.
/// - [NativeRegistrationPlugin.registerNative]: native code that registers
///   on the registry builder of the C library of `maplibre_native_ffi`
///   itself, such as source types whose tiles native code makes, without a
///   call into Dart per tile.
///
/// Plugin packages subclass it. The app sees only their subclass, and
/// [isAvailable] tells it whether the plugin is in the app on this
/// platform. Plugins don't work on web.
///
/// {@category Style}
/// {@subCategory Plugins}
@immutable
abstract class MapLibrePlugin {
  /// Creates a plugin.
  const MapLibrePlugin();

  /// The name of the plugin in messages, such as `debug overlays`.
  String get name;

  /// The address of the entry function of the plugin's module in this
  /// process, or null if the plugin has no module or the app doesn't contain
  /// it on this platform. Defaults to null.
  ///
  /// The entry function is the one that `export_plugin!` of the
  /// `mln-rs-plugin-c` crate exports. A plugin package declares it as an
  /// `@Native` function of its code asset and returns
  /// `Native.addressOf(entry).address`, or null if the asset is missing or
  /// on web, where no native library loads.
  int? get entryPoint => null;

  /// The configuration bytes that the entry function gets, if any.
  Uint8List? get config => null;

  /// Whether the app contains the plugin on this platform. Defaults to
  /// whether [entryPoint] is not null.
  ///
  /// A plugin that registers only with
  /// [NativeRegistrationPlugin.registerNative] overrides it, for
  /// example with whether its code asset is in the app. A plugin that is
  /// included has an [entryPoint] or is a [NativeRegistrationPlugin]. On
  /// web, plugins are never loaded, whatever it returns.
  bool get isIncluded => entryPoint != null;

  /// The style layer classes of the layer types that the plugin adds, by
  /// the `type` of the layer in the style.
  ///
  /// [StyleController.layers] reads the layers of these types as these
  /// classes, so that `layers.get<T>` finds them. Without an entry, they
  /// are an [UnknownStyleLayer].
  Map<String, PluginLayerFactory> get layerTypes => const {};

  /// The names of the source types that the plugin registers, their `type`
  /// in the style.
  ///
  /// [StyleController.sources] reads the sources of these types as a
  /// [PluginSource], so that [StyleSources.invalidateTiles] can load
  /// their tiles again. Without an entry, they are a plain [Source]. Like
  /// [layerTypes], the names are reserved and read this way even where the
  /// plugin is not [isIncluded]; a map there can't show such a source.
  ///
  /// Until plugin modules can add source types, only a
  /// [NativeRegistrationPlugin] registers them. Nothing checks that the
  /// names match what its native code registers, since the C API can't list
  /// the registered types: a source of a type missing here reads as a plain
  /// [Source], and [StyleSources.invalidateTiles] rejects it.
  Set<String> get sourceTypes => const {};

  /// Whether the app contains the plugin on this platform and it loaded, so
  /// that what it adds works.
  ///
  /// The plugin loads when the first map starts. If it fails to load, for
  /// example because it was built for another version of the engine, the
  /// map logs that to [MapLibreLog], runs without the plugin, and this turns
  /// false. Before the first map starts, it only tells whether the app
  /// contains the plugin.
  bool get isAvailable =>
      !kIsWeb && isIncluded && !PlatformRegistry.hasFailed(this);
}

/// A [MapLibrePlugin] whose native code registers on the registry builder of
/// the C library of `maplibre_native_ffi` itself, such as source types whose
/// tiles native code makes, without a call into Dart per tile.
///
/// It is part of `package:maplibre/unstable.dart`: the native code depends on
/// the C API of the exact `maplibre_native_ffi` version that
/// `maplibre_native` uses, which changes between versions, so it can change
/// in any release. A plugin package therefore depends on
/// `maplibre_native_ffi` itself, pinned to the exact version that its
/// native code is built against, so that `pub get` fails instead of the app
/// when an app's `maplibre_native` uses another version. It goes away once
/// plugin modules of mln-rs can add source types themselves.
///
/// {@category Style}
/// {@subCategory Plugins}
mixin NativeRegistrationPlugin on MapLibrePlugin {
  /// Registers what the plugin adds on the registry builder of the C library
  /// of `maplibre_native_ffi`, [NativeRegistration.builder].
  ///
  /// It is called once per registry build, when the first map or
  /// [OfflineManager] starts, after the plugin's module of
  /// [MapLibrePlugin.entryPoint] loaded, and only if
  /// [MapLibrePlugin.isIncluded] is true. A plugin package passes the
  /// builder, and the addresses of the C functions it needs from
  /// [NativeRegistration.lookup], to its native code, which registers on the
  /// builder, such as with `mln_registry_builder_register_source_type`,
  /// before the call returns. The builder is valid only during the call.
  ///
  /// The native code must be built against the C headers of the exact
  /// `maplibre_native_ffi` version that `maplibre_native` uses. That API
  /// changes between versions, and a mismatch is not found when the app
  /// builds.
  ///
  /// If it throws, the map logs the error to [MapLibreLog] and
  /// [MapLibrePlugin.isAvailable] turns false. What the plugin registered
  /// before the error stays registered, and the maps start as usual.
  ///
  /// A hot restart builds the registry again and calls it again. On web it
  /// is never called.
  void registerNative(NativeRegistration registration);
}

/// What [NativeRegistrationPlugin.registerNative] gets: the registry builder
/// and the functions of the C library of `maplibre_native_ffi`.
///
/// {@category Style}
/// {@subCategory Plugins}
abstract interface class NativeRegistration {
  /// The value of the `mln_registry_builder` handle that the plugin
  /// registers on.
  int get builder;

  /// The address of the function [symbol] of the C API, such as
  /// `mln_registry_builder_register_source_type`, in the
  /// `maplibre_native_ffi` library that the app loaded, or null if the
  /// library has no such function.
  ///
  /// The native code calls the C API through these addresses, so it needs
  /// no link to that library, whose name and place differ by platform.
  int? lookup(String symbol);
}
