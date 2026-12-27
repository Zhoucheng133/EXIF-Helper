# EXIF Helper

[简体中文](../README.md) · [MIT license](../LICENSE) · [Core library](https://github.com/Zhoucheng133/EXIF-Helper-Core)

<img src="../assets/icon.png" width="84" alt="EXIF Helper icon">

Edit or remove photo metadata and turn camera settings into watermarks on Android, iOS, Windows and macOS. EXIF Helper processes photos on your device and exports a copy, keeping the original intact.

<a href="https://apps.apple.com/us/app/exif-helper/id6817382650"><img src="../demo/appstore.svg" height="46" alt="Download on the App Store"></a>

<p>
  <img src="../demo/studio.png" width="73%" alt="Desktop watermark preview and field selector">
  <img src="../demo/phone.png" width="23%" alt="Mobile photo editor">
</p>

## Working with photos

On desktop, drag a photo into the window or choose **Open photo**. On mobile, choose **Files** or **Photos**. You can also start with the built-in [sample photo](sample.md), which uses fictional shooting data.

| Tool | What it does |
| --- | --- |
| Edit EXIF | Add or change camera, lens, exposure, date, GPS and altitude details. Clear a field to delete it. Enter or clear latitude and longitude together. The editor updates the changed tags and preserves the compressed image data. |
| Remove EXIF | Remove EXIF, common XMP and IPTC metadata, and comments. If a photo relies on an orientation tag, the app rotates or mirrors the pixels and re-encodes the image to preserve its appearance. |
| Watermark | Mix and match aperture, shutter speed, ISO, focal length, camera brand, camera model, lens model, date taken and GPS location. Recognized brands use a logo. Other brands appear as text. |

**Bottom strip** adds a white or black band below the frame. **Overlay** keeps the photo's dimensions and uses a gradient and text shadows for contrast. The layout adjusts to the selected fields. Long labels shrink, wrap and, if necessary, end with an ellipsis. Zoom in to inspect the preview or hold the comparison button to see the original.

You can fill in missing details in **Edit EXIF** and switch straight to **Watermark**. Watermark export renders the current values into the image pixels and re-encodes the photo without copying the original EXIF tags. To keep a copy with readable metadata, export separately from **Edit EXIF**. **Removing EXIF cannot erase text or locations already visible in the image.**

The app opens **JPEG and PNG** files and exports in the original format. Choose a destination on desktop or save to the photo library on mobile. Input images are limited to 100 million pixels and 65,535 pixels per side. Convert HEIC, HEIF or RAW files to JPEG or PNG first, keeping any metadata you need. [HEIC Converter](https://github.com/Zhoucheng133/HEIC-Converter) handles HEIC and HEIF.

## GPS watermarks and privacy

In **Watermark**, select **GPS location** and choose **Coordinates** or **Place**. Coordinates work offline. Only a requested place lookup contacts a geocoding service. The app rounds the photo's coordinates to three decimal places and uses HTTPS. It keeps the photo, filename and other EXIF fields on your device.

### AMap for locations in China

1. [Create an AMap Web Service API key](https://developer.amap.com/api/webservice/create-project-and-key).
2. Open **Settings → AMap Web Service key**, paste the key and save it. Return here to replace or clear it. The first AMap lookup also prompts for a missing key.
3. Choose **Place**. The app calls AMap's [coordinate conversion](https://developer.amap.com/api/webservice/guide/api/convert) and [reverse geocoding](https://developer.amap.com/api/webservice/guide/api/georegeo) services to get a city and district label.

Each user supplies their own key. The app stores it locally via `flutter_secure_storage` and sends it only to AMap when requesting its services. Build-time AMap keys are no longer supported. Coordinates remain available if the key is missing, the quota runs out or the request fails.

### Photon for other locations

The default [Photon demo server](https://github.com/komoot/photon#demo-server) uses data from [© OpenStreetMap contributors](https://www.openstreetmap.org/copyright). It requires no AMap key. The public server is for occasional lookups only and offers no availability guarantee. For frequent requests or wider distribution, [host your own Photon instance](https://github.com/komoot/photon#installation), expose `/reverse` over HTTPS, and set the host when building Flutter.

```sh
flutter build apk --split-per-abi --dart-define=PHOTON_HOST=photon.example.org
```

Replace the example hostname with your own, omitting the scheme and path. The app selects the provider using a local geographic outline, which is approximate near borders and coastlines. A failed lookup never forwards the coordinates to a second provider.

## Building from source

This project uses Flutter 3.41.6 with a Dart SDK requirement of 3.10 or later, and Go 1.23.4 or later. The Go library in `core/` is a separate Git submodule. After cloning the project, run these commands from the project root.

```sh
git submodule update --init --recursive
flutter pub get
```

Pick a target and build the native library before building the Flutter app. The root [build_core.sh](../build_core.sh) script installs each library in the location expected by the existing platform project.

| Platform | Build the core | Output | Build the app |
| --- | --- | --- | --- |
| Android | `./build_core.sh android` | `android/app/src/main/jniLibs/<ABI>/image.so` | `flutter build apk --split-per-abi` |
| iOS | `./build_core.sh ios` | `ios/libcore.xcframework` | `flutter build ios --release` |
| Windows | `./build_core.sh windows` | `windows/image.dll` | `flutter build windows` |
| macOS | `./build_core.sh macos` | `macos/image.dylib` | `flutter build macos` |

- With no arguments, the script builds for the current desktop platform. Combine targets with `./build_core.sh macos ios android`, or run `./build_core.sh all` on a Mac with all required toolchains to build all four native libraries.
- Android defaults to API 24 and builds arm64-v8a, armeabi-v7a and x86_64. Use NDK r28 or later where possible. Set `NDK_PATH` to select a specific installation. The current Android release configuration uses a debug signing key. Configure release signing before distribution.
- Apple targets require Xcode. The macOS library contains arm64 and x86_64 slices. The iOS XCFramework includes arm64 static libraries for devices and simulators. The existing Debug configuration links the simulator library. Release and Profile link the device library.
- The Windows core targets x64. Use Git Bash with MinGW-w64 or Zig. Build the Windows app on Windows.

Rerun the script for your target after changing the Go code. See [EXIF Helper Core](https://github.com/Zhoucheng133/EXIF-Helper-Core) for compiler options and standalone builds.

## Sponsor

If EXIF Helper is useful to you, consider [buying me a coffee](https://blog.z-server.top/sponsor/).
