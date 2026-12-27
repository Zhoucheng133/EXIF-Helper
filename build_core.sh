#!/usr/bin/env bash
# Build the Go libraries expected by the existing Flutter platform projects.
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: ./build_core.sh [macos | ios | android | windows | all] ...
Defaults to the local desktop platform. Apple targets require Xcode.
  CORE_INSTALL_ROOT   Alternate root for the platform output folders
  NDK_PATH            Android NDK directory (otherwise detected from the SDK)
  ANDROID_ABIS        Space-separated list, default: arm64-v8a armeabi-v7a x86_64
  ANDROID_API         Android API level, default: 24
  WINDOWS_CC          Windows x64 MinGW compiler or compatible CC command
HELP
}
fail() { printf 'build_core: %s\n' "$*" >&2; exit 1; }

case ${1:-} in
  --help|-h) usage; exit 0 ;;
  all)
    [[ $# == 1 ]] || fail "Use all by itself."
    set -- macos ios android windows
    ;;
esac
command -v go >/dev/null || fail "Install Go first."
host=$(go env GOHOSTOS)
if [[ $# == 0 ]]; then
  case "$host" in
    darwin) set -- macos ;;
    windows) set -- windows ;;
    *) fail "Specify android or windows on this host." ;;
  esac
fi
for platform in "$@"; do
  case "$platform" in
    macos|ios) [[ "$host" == darwin ]] || fail "$platform requires macOS and Xcode." ;;
    windows|android) ;;
    *) usage >&2; fail "Unknown target: $platform" ;;
  esac
done

root=$(cd "$(dirname "$0")" && pwd)
[[ -f "$root/core/go.mod" ]] || fail "Run git submodule update --init core first."
dest=${CORE_INSTALL_ROOT:-$root}
mkdir -p "$dest"
dest=$(cd "$dest" && pwd)
cd "$root/core"
mkdir -p build
work=$(mktemp -d "$PWD/build/.bundle.XXXXXXXX")
trap 'rm -rf "$work"' EXIT

build_shared() {
  local system=$1 arch=$2 compiler=$3 output=$4 extra=${5:-}
  printf 'Building %s/%s…\n' "$system" "$arch"
  CGO_ENABLED=1 GOOS="$system" GOARCH="$arch" CC="$compiler" \
    go build -trimpath -buildmode=c-shared -ldflags="-s -w $extra" -o "$output" .
}

install_library() {
  local source=$1 path="$dest/$2"
  [[ -s "$source" ]] || fail "Missing library $source"
  mkdir -p "$(dirname "$path")"
  mv -f "$source" "$path"
  echo "Installed $path"
}

build_macos() {
  local arch
  for arch in arm64 amd64; do
    MACOSX_DEPLOYMENT_TARGET=12.0 build_shared darwin "$arch" clang \
      "$work/$arch.dylib" '-extldflags=-Wl,-install_name,@rpath/image.dylib'
  done
  xcrun lipo -create "$work/arm64.dylib" "$work/amd64.dylib" -output "$work/image.dylib"
  install_library "$work/image.dylib" macos/image.dylib
}

build_windows() {
  local compiler=${WINDOWS_CC:-}
  if [[ -z "$compiler" ]]; then
    if command -v x86_64-w64-mingw32-gcc >/dev/null; then
      compiler=x86_64-w64-mingw32-gcc
    elif [[ "$host" == windows ]] && command -v gcc >/dev/null; then
      compiler=gcc
    elif command -v zig >/dev/null; then
      compiler="zig cc -target x86_64-windows-gnu"
    else
      fail "Install MinGW-w64 or Zig, or set WINDOWS_CC."
    fi
  fi
  build_shared windows amd64 "$compiler" "$work/image.dll"
  install_library "$work/image.dll" windows/image.dll
}

android_ndk() {
  local ndk=${NDK_PATH:-${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}}
  local sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
  if [[ -z "$ndk" ]]; then
    if [[ -z "$sdk" ]]; then
      case "$host" in
        darwin) sdk="$HOME/Library/Android/sdk" ;;
        windows) sdk="${LOCALAPPDATA:-$HOME/AppData/Local}/Android/Sdk" ;;
        *) sdk="$HOME/Android/Sdk" ;;
      esac
    fi
    [[ -d "$sdk/ndk" ]] || fail "Set NDK_PATH to an installed Android NDK."
    local version
    version=$(cd "$sdk/ndk" && printf '%s\n' [0-9]*/ | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)
    ndk="$sdk/ndk/$version"
  fi
  [[ -d "$ndk/toolchains/llvm" ]] || fail "Invalid NDK_PATH: $ndk"
  cd "$ndk" && pwd
}

build_android() {
  local ndk compiler api=${ANDROID_API:-24} abi arch triple
  local -a abis
  [[ "$api" =~ ^[0-9]+$ ]] || fail "ANDROID_API must be an integer."
  read -r -a abis <<< "${ANDROID_ABIS:-arm64-v8a armeabi-v7a x86_64}"
  [[ -n "${abis[0]:-}" ]] || fail "Specify at least one Android ABI."
  ndk=$(android_ndk)
  compiler="$ndk/toolchains/llvm/prebuilt/$host-x86_64/bin/clang"
  if [[ "$host" == windows ]]; then compiler=$(cygpath -m "$compiler.exe"); fi
  [[ -x "$compiler" ]] || fail "Missing Android compiler: $compiler"
  for abi in "${abis[@]}"; do
    case "$abi" in
      arm64-v8a) arch=arm64; triple=aarch64-linux-android ;;
      armeabi-v7a) arch=arm; triple=armv7a-linux-androideabi ;;
      x86_64) arch=amd64; triple=x86_64-linux-android ;;
      *) fail "Unknown Android ABI: $abi" ;;
    esac
    mkdir -p "$work/$abi"
    build_shared android "$arch" "\"$compiler\" --target=$triple$api" \
      "$work/$abi/image.so" '-extldflags=-Wl,-z,max-page-size=16384'
  done
  for abi in "${abis[@]}"; do
    install_library "$work/$abi/image.so" "android/app/src/main/jniLibs/$abi/image.so"
  done
}

for platform in "$@"; do
  case "$platform" in
    macos) build_macos ;;
    windows) build_windows ;;
    ios) bash ./build_ios.sh "$dest/ios" ;;
    android) build_android ;;
  esac
done
