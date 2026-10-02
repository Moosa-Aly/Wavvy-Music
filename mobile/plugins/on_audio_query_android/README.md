# on_audio_query_android (Wavvy vendored copy)

The Android implementation of [`on_audio_query`](https://pub.dev/packages/on_audio_query)
by Lucas Josino (MIT-style license, see `LICENSE`). This copy is **vendored into the
Wavvy repo** and pinned from the app's `pubspec.yaml` via `dependency_overrides` —
the pub-cache copy is no longer consulted.

## Provenance

| | |
|---|---|
| **Upstream package** | `on_audio_query_android` 1.1.0 (pub.dev) |
| **Upstream archive sha256** | `c0b946011ee7aa8ec76b21837f0cb0007120ac291202ed6c6fb4c498ba2ff6fe` (as locked in `mobile/pubspec.lock` before vendoring) |
| **Vendored on** | 2026-10-03 (Day 3, Batch 5) |
| **Vendored version** | `1.1.0+wavvy.1` — build metadata is ignored by version constraints, so `on_audio_query 2.9.0`'s `^1.1.0` constraint on this package still resolves |
| **Pinned by** | `mobile/pubspec.yaml` → `dependency_overrides: on_audio_query_android: path: plugins/on_audio_query_android` |
| **Only modified file** | `android/build.gradle` (diff below) + the `version:` line in `pubspec.yaml` |

## Why this package is vendored

Upstream 1.1.0 (last published Jan 2023) predates the Android Gradle Plugin 8 /
SDK 36 / JDK 17 toolchain this project builds with, and it is **hard-incompatible**
with it. From Day 1 (2026-10-01) the build was unblocked by patching the package
**inside the local pub cache** — a fix that dies on `flutter pub cache repair` or on
any fresh clone/machine. Vendoring makes the repo self-sufficient: the patched
source lives in version control, and the pub cache can be wiped at any time.

## The patch (`android/build.gradle`, unified diff vs pristine upstream 1.1.0)

```diff
--- a/android/build.gradle	(upstream on_audio_query_android 1.1.0, pub.dev)
+++ b/android/build.gradle	(Wavvy vendored copy)
@@ -25,7 +25,9 @@
 apply plugin: 'kotlin-android'
 
 android {
-    compileSdkVersion 33
+    compileSdkVersion 36
+    namespace 'com.lucasjosino.on_audio_query'
+
 
     sourceSets {
         main.java.srcDirs += 'src/main/kotlin'
@@ -33,6 +35,11 @@
     defaultConfig {
         minSdkVersion 16
     }
+    compileOptions {
+        sourceCompatibility JavaVersion.VERSION_17
+        targetCompatibility JavaVersion.VERSION_17
+    }
+
 }
 
 dependencies {
```

### Why each change is required

1. **`namespace 'com.lucasjosino.on_audio_query'`** — AGP 8 removed automatic
   namespace derivation from the AndroidManifest package attribute; a library
   project without a `namespace` **fails configuration** under the AGP 8.x used by
   this project's Gradle setup. Upstream never shipped one.
2. **`compileSdkVersion 36`** — the plugin's transitive androidx dependencies
   (e.g. `androidx.lifecycle`) resolve to versions built against SDK 34/35/36;
   compiling against upstream's SDK 33 fails with
   "dependency X requires libraries and applications that depend on it to compile
   against version 34 or later". The build environment uses Android SDK 36.
3. **Java 17 `compileOptions`** — upstream ships no `compileOptions` block
   (toolchain defaults to Java 1.8), while the app and Kotlin toolchain target
   JVM 17 (`D:\Android\jdk-17`); the mismatch produces
   "Cannot inline bytecode built with JVM target 17 into bytecode being built with
   JVM target 1.8" style failures. Explicitly aligning source/target to 17 fixes it.

Everything else in the file is **upstream stock and intentionally untouched** —
including the `buildscript` block (AGP 4.1.3 classpath, Kotlin 1.6.10) and the
dependencies (`kotlinx-coroutines` 1.6.4, `lifecycle-viewmodel-ktx` 2.3.1). The
parent project's Gradle overrides make this compile as-is; **do not "modernize"
these versions** — that is out of scope and risks new breakage.

## Maintenance notes

- To update: re-vendor from a fresh upstream copy, re-apply exactly the diff above,
  and keep the `+wavvy.N` build-metadata suffix bumped.
- Possible future improvement: publish this patched package as a Pikkle Labs git
  fork and switch the override to a `git:` reference (decided against on Day 3).
- ⚠️ Windows quirk found on Day 3: `flutter pub cache repair` only reinstalls
  packages in the *current* project's dependency graph. Because the override
  removes hosted `on_audio_query_android` from the graph, the old patched pub-cache
  copy is *not* restored/replaced by a repair — it was deleted manually and
  pristine 1.1.0 re-fetched with
  `dart pub cache add on_audio_query_android --version 1.1.0` to prove the build
  uses only this vendored copy. Either way, the repo build is cache-independent.
- Building with this path dependency on Windows also requires either Developer
  Mode (symlinks) or desktop targets disabled (`flutter config
  --no-enable-windows-desktop --no-enable-linux-desktop`) — Wavvy mobile uses the
  latter since the desktop app is Electron, not Flutter.
