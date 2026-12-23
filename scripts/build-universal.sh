#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: scripts/build-universal.sh [--config PATH] [--clean] [--skip-build]

Build ppc, i386, x86_64, and arm64 thin apps, then assemble dist/Sailplane.app.
Machine-specific paths come from local-build-config.sh.

Options:
  --arch ARCH       Build only one thin app: ppc, i386, x86_64, arm64, or all.
  --skip-assemble  Build thin app slices without assembling the universal app.
USAGE
}

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
config="$repo_root/local-build-config.sh"
clean=0
skip_build=0
target_arch=all
skip_assemble=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --config) config="$2"; shift 2 ;;
    --clean) clean=1; shift ;;
    --skip-build) skip_build=1; shift ;;
    --arch) target_arch="$2"; shift 2 ;;
    --skip-assemble) skip_assemble=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

case "$target_arch" in
  all|ppc|i386|x86_64|arm64) ;;
  *) echo "unknown architecture: $target_arch" >&2; usage >&2; exit 2 ;;
esac

if [ ! -f "$config" ]; then
  echo "missing config: $config" >&2
  echo "copy scripts/build-config.example.sh to local-build-config.sh and fill in paths" >&2
  exit 1
fi

# shellcheck source=/dev/null
. "$config"

require_var() {
  local name=$1
  local value="${!name:-}"
  if [ -z "$value" ]; then
    echo "required config variable is empty: $name" >&2
    exit 1
  fi
}

require_file() {
  local name=$1
  local value
  require_var "$name"
  value="${!name}"
  if [ ! -e "$value" ]; then
    echo "$name does not exist: $value" >&2
    exit 1
  fi
}

join_extra_cmake_args() {
  local prefix=$1
  local bundle_var="${prefix}_BUNDLE_LIBS"
  local extra_var="${prefix}_FFMPEG_EXTRA_LIBS"
  local curl_var="${prefix}_CURL_ROOT"
  local openssl_var="${prefix}_OPENSSL_ROOT"
  local zlib_var="${prefix}_ZLIB_ROOT"
  cmake_bundle_libs="${!bundle_var:-}"
  cmake_ffmpeg_extra_libs="${!extra_var:-}"
  cmake_curl_root="${!curl_var:-}"
  cmake_openssl_root="${!openssl_var:-}"
  cmake_zlib_root="${!zlib_var:-}"
}

build_slice() {
  local name=$1 arch=$2 compiler=$3 sdk_root=$4 cpu=$5 deployment=$6 ffmpeg_root=$7 tdlib=$8 prefix=$9
  local build_dir="$TELEGRAM_PPC_BUILD_ROOT/build-$name"

  if [ "$clean" -eq 1 ]; then
    rm -rf "$build_dir"
  fi
  mkdir -p "$build_dir"

  if [ "$skip_build" -eq 0 ]; then
    join_extra_cmake_args "$prefix"
    cmake_args=(
      -S "$repo_root"
      -B "$build_dir"
      -G "Unix Makefiles"
      -DCMAKE_SYSTEM_NAME=Darwin \
      -DCMAKE_CXX_COMPILER="$compiler" \
      -DCMAKE_OBJCXX_COMPILER="$compiler" \
      -DCMAKE_OSX_SYSROOT="$sdk_root" \
      -DCMAKE_OSX_DEPLOYMENT_TARGET="$deployment" \
      -DCMAKE_OSX_ARCHITECTURES="$arch" \
      -DCMAKE_BUILD_TYPE=Release \
      -DTELEGRAM_PPC_CPU_TARGET="$cpu" \
      -DTELEGRAM_PPC_DEPENDENCY_ROOTS="${TELEGRAM_PPC_DEPENDENCY_ROOTS:-}" \
      -DTELEGRAM_PPC_MIN_SYSTEM_VERSION="$deployment" \
      -DTELEGRAM_PPC_VERSION="${TELEGRAM_PPC_VERSION:-0.2.1}" \
      -DTELEGRAM_PPC_BUILD_NUMBER="${TELEGRAM_PPC_BUILD_NUMBER:-0}" \
      -DTELEGRAM_PPC_FFMPEG_ROOT="$ffmpeg_root" \
      -DTELEGRAM_PPC_FFMPEG_LINKAGE="$TELEGRAM_PPC_FFMPEG_LINKAGE" \
      -DTELEGRAM_PPC_FFMPEG_EXTRA_LIBS="$cmake_ffmpeg_extra_libs" \
      -DTELEGRAM_PPC_TDLIB_LIBRARY="$tdlib" \
      -DTELEGRAM_PPC_CURL_ROOT="$cmake_curl_root" \
      -DTELEGRAM_PPC_OPENSSL_ROOT="$cmake_openssl_root" \
      -DTELEGRAM_PPC_ZLIB_ROOT="$cmake_zlib_root" \
      -DTELEGRAM_PPC_BUNDLE_LIBS="$cmake_bundle_libs" \
      -DTELEGRAM_PPC_CA_BUNDLE="${TELEGRAM_PPC_CA_BUNDLE:-}" \
      -DTELEGRAM_PPC_INSTALL_NAME_TOOL="$TELEGRAM_PPC_INSTALL_NAME_TOOL"
    )
    if [ -n "${TELEGRAM_PPC_CMAKE_ARGS:-}" ]; then
      # Word splitting is intentional for local one-off CMake overrides.
      # shellcheck disable=SC2206
      cmake_args+=($TELEGRAM_PPC_CMAKE_ARGS)
    fi
    cmake "${cmake_args[@]}"
    cmake --build "$build_dir" -- -j"${TELEGRAM_PPC_JOBS:-2}"
    normalize_bundle "$build_dir/Sailplane.app"
    verify_relocatable_bundle "$build_dir/Sailplane.app"
  fi
}

copy_or_lipo() {
  local output=$1
  shift
  if [ "$#" -eq 1 ]; then
    cp -f "$1" "$output"
  else
    "$TELEGRAM_PPC_LIPO" -create "$@" -output "$output"
  fi
}

list_framework_names() {
  local framework_dir=$1
  [ -d "$framework_dir" ] || return 0
  find "$framework_dir" -maxdepth 1 -type f | while read -r framework_file; do
    basename "$framework_file"
  done
}

normalize_bundle() {
  local app=$1
  local fw="$app/Contents/Frameworks"
  local target load name

  find "$fw" -maxdepth 1 -type f -name "*.dylib" | while read -r target; do
    name="$(basename "$target")"
    "$TELEGRAM_PPC_INSTALL_NAME_TOOL" -id "@executable_path/../Frameworks/$name" "$target" 2>/dev/null || true
  done

  {
    printf '%s\n' "$app/Contents/MacOS/Sailplane"
    find "$fw" -maxdepth 1 -type f -name "*.dylib"
  } | while read -r target; do
    "$TELEGRAM_PPC_OTOOL" -L "$target" | awk '/^[[:space:]]/ {print $1}' | while read -r load; do
      [ -n "$load" ] || continue
      name="$(basename "$load")"
      [ -e "$fw/$name" ] || continue
      case "$load" in
        @executable_path/*|/System/*) continue ;;
      esac
      "$TELEGRAM_PPC_INSTALL_NAME_TOOL" -change "$load" "@executable_path/../Frameworks/$name" "$target" 2>/dev/null || true
    done
  done
}

verify_bundle() {
  local app=$1

  "$TELEGRAM_PPC_LIPO" "$app/Contents/MacOS/Sailplane" -verify_arch ppc i386 x86_64 arm64
  verify_relocatable_bundle "$app"
}

verify_relocatable_bundle() {
  local app=$1
  local forbidden_pattern="${TELEGRAM_PPC_FORBIDDEN_LOAD_PATH_PATTERN:-/opt/local|/home/|/mnt/|/tmp/}"
  local bad_loads bad_bundled_loads

  bad_loads="$(
    {
      printf '%s\n' "$app/Contents/MacOS/Sailplane"
      find "$app/Contents/Frameworks" -maxdepth 1 -type f -name "*.dylib"
    } | while read -r target; do
      "$TELEGRAM_PPC_OTOOL" -L "$target" 2>/dev/null | awk '/^[[:space:]]/ {print $1}' | grep -E "$forbidden_pattern" || true
    done | sort -u
  )"

  if [ -n "$bad_loads" ]; then
    echo "bundle contains non-relocatable load commands:" >&2
    echo "$bad_loads" >&2
    exit 1
  fi

  bad_bundled_loads="$(
    {
      printf '%s\n' "$app/Contents/MacOS/Sailplane"
      find "$app/Contents/Frameworks" -maxdepth 1 -type f -name "*.dylib"
    } | while read -r target; do
      "$TELEGRAM_PPC_OTOOL" -L "$target" 2>/dev/null | awk '/^[[:space:]]/ {print $1}' | while read -r load; do
        [ -n "$load" ] || continue
        name="$(basename "$load")"
        [ -e "$app/Contents/Frameworks/$name" ] || continue
        case "$load" in
          @executable_path/*|@loader_path/*|@rpath/*) continue ;;
        esac
        printf '%s -> %s\n' "$target" "$load"
      done
    done | sort -u
  )"

  if [ -n "$bad_bundled_loads" ]; then
    echo "bundle references bundled libraries through non-bundle load paths:" >&2
    echo "$bad_bundled_loads" >&2
    exit 1
  fi

  verify_ppc_tdlib_patch "$app"
  TELEGRAM_PPC_LIPO="$TELEGRAM_PPC_LIPO" TELEGRAM_PPC_OTOOL="$TELEGRAM_PPC_OTOOL" \
    bash "$repo_root/scripts/ci/verify-tiger-imports.sh" "$app"
}

verify_ppc_tdlib_patch() {
  local app=$1
  local tdlib="$app/Contents/Frameworks/libtdjson.dylib"
  local tmpdir slice

  [ -f "$tdlib" ] || return 0
  "$TELEGRAM_PPC_LIPO" "$tdlib" -verify_arch ppc >/dev/null 2>&1 ||
    "$TELEGRAM_PPC_LIPO" "$tdlib" -verify_arch ppc7400 >/dev/null 2>&1 ||
    return 0

  tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/sailplane-tdlib-verify.XXXXXX")"
  slice="$tmpdir/libtdjson-ppc.dylib"
  if "$TELEGRAM_PPC_LIPO" -info "$tdlib" 2>/dev/null | grep -q "Non-fat"; then
    slice="$tdlib"
  else
    "$TELEGRAM_PPC_LIPO" "$tdlib" -thin ppc -output "$slice" 2>/dev/null ||
      "$TELEGRAM_PPC_LIPO" "$tdlib" -thin ppc7400 -output "$slice"
  fi

  if LC_ALL=C grep -a -q "TDLib requires little-endian platform" "$slice"; then
    rm -rf "$tmpdir"
    echo "PPC libtdjson.dylib contains upstream little-endian abort; use the PPCPorts big-endian patch" >&2
    exit 1
  fi

  rm -rf "$tmpdir"
}

assemble_universal() {
  local dist="${TELEGRAM_PPC_DIST_DIR:-$repo_root/dist}"
  local app="$dist/Sailplane.app"
  local ppc_app="$TELEGRAM_PPC_BUILD_ROOT/build-ppc/Sailplane.app"
  local i386_app="$TELEGRAM_PPC_BUILD_ROOT/build-i386/Sailplane.app"
  local x64_app="$TELEGRAM_PPC_BUILD_ROOT/build-x86_64/Sailplane.app"
  local arm64_app="$TELEGRAM_PPC_BUILD_ROOT/build-arm64/Sailplane.app"

  rm -rf "$app"
  mkdir -p "$dist"
  cp -a "$arm64_app" "$app"
  local cpu
  for cpu in g4 g5; do
    cp "$ppc_app/Contents/MacOS/Sailplane-$cpu" "$app/Contents/MacOS/"
  done

  python3 - "$app/Contents/Info.plist" <<'PY'
import plistlib
import sys

path = sys.argv[1]
with open(path, "rb") as source:
    info = plistlib.load(source)
info["LSMinimumSystemVersion"] = "10.4"
info["LSMinimumSystemVersionByArchitecture"] = {
    "ppc": "10.4", "i386": "10.4", "x86_64": "10.5", "arm64": "11.0"
}
with open(path, "wb") as output:
    plistlib.dump(info, output)
PY

  "$TELEGRAM_PPC_LIPO" -create \
    "$ppc_app/Contents/MacOS/Sailplane" \
    "$i386_app/Contents/MacOS/Sailplane" \
    "$x64_app/Contents/MacOS/Sailplane" \
    "$arm64_app/Contents/MacOS/Sailplane" \
    -output "$app/Contents/MacOS/Sailplane"

  {
    list_framework_names "$ppc_app/Contents/Frameworks"
    list_framework_names "$i386_app/Contents/Frameworks"
    list_framework_names "$x64_app/Contents/Frameworks"
    list_framework_names "$arm64_app/Contents/Frameworks"
  } | sort -u | while read -r name; do
    [ -n "$name" ] || continue
    inputs=()
    [ -e "$ppc_app/Contents/Frameworks/$name" ] && inputs+=("$ppc_app/Contents/Frameworks/$name")
    [ -e "$i386_app/Contents/Frameworks/$name" ] && inputs+=("$i386_app/Contents/Frameworks/$name")
    [ -e "$x64_app/Contents/Frameworks/$name" ] && inputs+=("$x64_app/Contents/Frameworks/$name")
    [ -e "$arm64_app/Contents/Frameworks/$name" ] && inputs+=("$arm64_app/Contents/Frameworks/$name")
    copy_or_lipo "$app/Contents/Frameworks/$name" "${inputs[@]}"
  done

  normalize_bundle "$app"
  verify_bundle "$app"

  "$TELEGRAM_PPC_LIPO" -info "$app/Contents/MacOS/Sailplane"
  echo "built $app"
}

require_file TELEGRAM_PPC_SDK_ROOT
require_file TELEGRAM_PPC_INSTALL_NAME_TOOL
require_file TELEGRAM_PPC_OTOOL
require_file TELEGRAM_PPC_LIPO

if [ "$skip_build" -eq 0 ]; then
  if [ "$target_arch" = all ] || [ "$target_arch" = ppc ]; then
    require_file TELEGRAM_PPC_PPC_CXX
    require_file TELEGRAM_PPC_PPC_TDLIB_LIBRARY
    require_file TELEGRAM_PPC_PPC_FFMPEG_ROOT
    require_file TELEGRAM_PPC_PPC_CURL_ROOT
    require_file TELEGRAM_PPC_PPC_OPENSSL_ROOT
    require_file TELEGRAM_PPC_PPC_ZLIB_ROOT
  fi
  if [ "$target_arch" = all ] || [ "$target_arch" = i386 ]; then
    require_file TELEGRAM_PPC_I386_CXX
    require_file TELEGRAM_PPC_I386_TDLIB_LIBRARY
    require_file TELEGRAM_PPC_I386_FFMPEG_ROOT
    require_file TELEGRAM_PPC_I386_CURL_ROOT
    require_file TELEGRAM_PPC_I386_OPENSSL_ROOT
    require_file TELEGRAM_PPC_I386_ZLIB_ROOT
  fi
  if [ "$target_arch" = all ] || [ "$target_arch" = x86_64 ]; then
    require_file TELEGRAM_PPC_X86_64_CXX
    require_file TELEGRAM_PPC_X86_64_TDLIB_LIBRARY
    require_file TELEGRAM_PPC_X86_64_FFMPEG_ROOT
    require_file TELEGRAM_PPC_X86_64_CURL_ROOT
    require_file TELEGRAM_PPC_X86_64_OPENSSL_ROOT
    require_file TELEGRAM_PPC_X86_64_ZLIB_ROOT
  fi
  if [ "$target_arch" = all ] || [ "$target_arch" = arm64 ]; then
    require_file TELEGRAM_PPC_ARM64_CXX
    require_file TELEGRAM_PPC_ARM64_SDK_ROOT
    require_file TELEGRAM_PPC_ARM64_TDLIB_LIBRARY
    require_file TELEGRAM_PPC_ARM64_FFMPEG_ROOT
    require_file TELEGRAM_PPC_ARM64_CURL_ROOT
    require_file TELEGRAM_PPC_ARM64_OPENSSL_ROOT
    require_file TELEGRAM_PPC_ARM64_ZLIB_ROOT
  fi

  mkdir -p "$TELEGRAM_PPC_BUILD_ROOT"
  if [ "$target_arch" = all ] || [ "$target_arch" = ppc ]; then
    echo "Building PowerPC baseline (G3)"
    build_slice ppc ppc "$TELEGRAM_PPC_PPC_CXX" "$TELEGRAM_PPC_SDK_ROOT" generic 10.4 "$TELEGRAM_PPC_PPC_FFMPEG_ROOT" "$TELEGRAM_PPC_PPC_TDLIB_LIBRARY" TELEGRAM_PPC_PPC
    for cpu in g4 g5; do
      echo "Building PowerPC $cpu"
      build_slice "ppc-$cpu" ppc "$TELEGRAM_PPC_PPC_CXX" "$TELEGRAM_PPC_SDK_ROOT" "$cpu" 10.4 "$TELEGRAM_PPC_PPC_FFMPEG_ROOT" "$TELEGRAM_PPC_PPC_TDLIB_LIBRARY" TELEGRAM_PPC_PPC
      cp "$TELEGRAM_PPC_BUILD_ROOT/build-ppc-$cpu/Sailplane.app/Contents/MacOS/Sailplane" \
        "$TELEGRAM_PPC_BUILD_ROOT/build-ppc/Sailplane.app/Contents/MacOS/Sailplane-$cpu"
    done
  fi
  if [ "$target_arch" = all ] || [ "$target_arch" = i386 ]; then
    build_slice i386 i386 "$TELEGRAM_PPC_I386_CXX" "$TELEGRAM_PPC_SDK_ROOT" intel 10.4 "$TELEGRAM_PPC_I386_FFMPEG_ROOT" "$TELEGRAM_PPC_I386_TDLIB_LIBRARY" TELEGRAM_PPC_I386
  fi
  if [ "$target_arch" = all ] || [ "$target_arch" = x86_64 ]; then
    build_slice x86_64 x86_64 "$TELEGRAM_PPC_X86_64_CXX" "$TELEGRAM_PPC_SDK_ROOT" intel 10.5 "$TELEGRAM_PPC_X86_64_FFMPEG_ROOT" "$TELEGRAM_PPC_X86_64_TDLIB_LIBRARY" TELEGRAM_PPC_X86_64
  fi
  if [ "$target_arch" = all ] || [ "$target_arch" = arm64 ]; then
    build_slice arm64 arm64 "$TELEGRAM_PPC_ARM64_CXX" "$TELEGRAM_PPC_ARM64_SDK_ROOT" native 11.0 "$TELEGRAM_PPC_ARM64_FFMPEG_ROOT" "$TELEGRAM_PPC_ARM64_TDLIB_LIBRARY" TELEGRAM_PPC_ARM64
  fi

fi

if [ "$skip_assemble" -eq 0 ]; then
  assemble_universal
fi
