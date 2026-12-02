# Android

- **MapLibre presents to the `ANativeWindow` of a Flutter `SurfaceProducer`'s
  Surface (an `androidWindow` target), on an OpenGL ES device that the C
  library creates once for the process, on the session's core worker.**
  This is zero-copy, works with Impeller and the ImageReader backend, and
  leaves the plugin without native code: Dart gets the window from
  `ANativeWindow_fromSurface` of `libandroid.so` with its thread's `JNIEnv*`
  (read through the JavaVM's `GetEnv`, as `package:jni` exposes neither
  publicly), releases its reference once the session took its own, and
  `initAndroid` gets the application context once. OpenGL ES, not Vulkan:
  it runs on every device, while Vulkan 1.1 drivers are missing or
  unreliable on many older ones. This replaced a JNI shim
  with its own EGL setup, Vulkan device and a render thread for
  caller-graphics-thread EGL sessions.
- **`onSurfaceCleanup` releases the session's target and pauses frame
  demands, and `onSurfaceAvailable` gives the session the current Surface
  again and resumes.** They are a guard: `createSurfaceProducer()` gives the
  `manual` lifecycle, under which Flutter keeps the Surface while the app is
  in the background and calls neither. Flutter cleans up only a
  `resetInBackground` producer, when Android asks the app to trim memory.
  The session keeps its own reference to the window, so
  a frame in flight while Flutter destroys it finishes with
  `targetNotReady`. Both act on the session that is attached when their
  turn on the renderer's GPU queue comes: a sleeping map (see
  `architecture.md`) has none, and its next session attaches to the current
  Surface. A resize that makes Flutter hand out a new Surface moves
  the session there with `setTarget`; otherwise it is a
  session resize.
- **Sessions end with `RenderSessionHandle.release()`, not `abandon()`.**
  Release detaches a core-worker session off the UI thread and completes once
  no library thread touches the target, after which the plugin frees its
  texture or surface. Abandon blocked the UI thread on the map's tile work
  and GPU queue. Release reports nothing about kept objects; a Vulkan
  swapchain is kept only when the process exits or its queue fails to drain.
- **HTTP follows the app's network security config (0.202610.3), so
  cleartext needs the app's permission.** The example permits it for
  127.0.0.1 and localhost in its debug source set only, for the local test
  server of the integration tests.
- **The plugin ships no TLS verifier code.** The C library embeds the dex of
  its rustls-platform-verifier helper and loads it in `mln_android_init`, so
  the APK needs no Java classes or keep rules for it.
- **Listeners that Dart implements through jnigen reach map state only
  through a holder that dispose empties, and Kotlin clears callbacks before
  releasing what holds them.** jnigen keeps each implementation in a static
  map until the Java VM collects its proxy, so a listener that holds the map
  keeps it alive (#706). `AndroidPlugin`'s `SurfaceTexture` is that holder,
  one per texture, so a late callback of a replaced texture reaches nothing.
