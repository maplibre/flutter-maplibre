---
title: 'Platform setup'
icon: lucide/monitor-smartphone
description: 'The setup steps that each platform needs, such as permissions and minimum versions.'
---

# Platform setup

This page lists the setup steps of each platform. Required steps are listed
first, optional steps are collapsed below them. See [Installation](setup.md) for the minimum versions.

## Web

The first map loads the map library, about 2.8 MB compressed, from the
[jsDelivr](https://www.jsdelivr.com/) CDN. Browsers cache it after that.

??? note "Optional: load the map library before the first map"

    Call `MapLibreMap.preload()` at app start, without awaiting it, so that the
    library downloads while the app shows other pages:

    ```dart title="lib/main.dart"
    void main() {
      unawaited(MapLibreMap.preload());
      runApp(const MyApp());
    }
    ```

    To start the download while Flutter itself loads, also preload the
    WebAssembly file in the `<head>` tag of your `web/index.html` file:

    ```html title="web/index.html"
    <link rel="preload" as="fetch" crossorigin
      href="https://cdn.jsdelivr.net/npm/@maplibre/native-ffi-runtime-webgl@0.202612.2/maplibre_native_ffi_bg.wasm">
    ```

??? note "Optional: host the map library yourself"

    Set `window.flutterMapLibre` in the `<head>` tag of your `web/index.html`
    file. Both options are optional:

    ```html title="web/index.html" hl_lines="5-10"
    <!DOCTYPE html>
    <html>
    <head>
        <!-- other html -->
        <script>
          window.flutterMapLibre = {
            nativeFfiBaseUrl: '/mln/native-ffi/dist',
            nativeFfiRuntimeBaseUrl: '/mln/native-ffi-runtime-webgl',
          };
        </script>
    </head>
    </html>
    ```

    | Option                    | Default  | Description                                                                                                      |
    |---------------------------|----------|------------------------------------------------------------------------------------------------------------------|
    | `nativeFfiBaseUrl`        | jsDelivr | The URL of the `dist` folder of the npm package `@maplibre/native-ffi`, version 0.202612.2.                      |
    | `nativeFfiRuntimeBaseUrl` | jsDelivr | The URL of the folder of the npm package `@maplibre/native-ffi-runtime-webgl`, version 0.202612.2, with its `.wasm` files. |

## Android

??? note "Optional: load styles or tiles over `http://`"

    Android blocks plain `http://` by default. Permit cleartext for the hosts
    that need it in a
    [network security config](https://developer.android.com/privacy-and-security/security-config).

## iOS

**Required:**

1. Raise `IPHONEOS_DEPLOYMENT_TARGET` of the Runner target in
   `ios/Runner.xcodeproj` to 15.0 if your app targets an older version.
2. Use Swift Package Manager, Flutter's default. If you turned it off, turn
   it on again:

    ```bash
    flutter config --enable-swift-package-manager
    ```

??? note "Optional: build for simulators on Apple Silicon only"

    The C library is published for devices and arm64 simulators. If a
    simulator build fails to link the x86_64 slice, exclude it in
    `ios/Flutter/Debug.xcconfig` and `ios/Flutter/Release.xcconfig`:

    ```text title="ios/Flutter/Debug.xcconfig"
    EXCLUDED_ARCHS[sdk=iphonesimulator*] = x86_64
    ```

## macOS

**Required:**

1. Raise `MACOSX_DEPLOYMENT_TARGET` of the Runner target in
   `macos/Runner.xcodeproj` to 14.3, as Flutter's template sets an older one.
2. Sandboxed apps need the outgoing network entitlement to load styles and
   tiles. Add it to `macos/Runner/DebugProfile.entitlements` and
   `macos/Runner/Release.entitlements`:

    ```xml
    <key>com.apple.security.network.client</key>
    <true/>
    ```

3. Use Swift Package Manager, Flutter's default. If you turned it off, turn
   it on again:

    ```bash
    flutter config --enable-swift-package-manager
    ```

## Linux

**Required:** building needs the GTK and libepoxy development packages:

```bash
sudo apt install libgtk-3-dev libepoxy-dev
```
