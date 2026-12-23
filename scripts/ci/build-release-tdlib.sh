#!/usr/bin/env bash
set -euo pipefail

arch=$1
root=$2
repo_root=$(cd "$(dirname "$0")/../.." && pwd)
jobs=${TELEGRAM_PPC_JOBS:-2}
upper=${arch^^}
toolchain=()
case "$arch" in
  ppc|i386)
    sdk=$DARWIN_LEGACY_SDK_ROOT
    deployment=10.4
    zlib=$root/deps/zlib
    openssl=$root/deps/openssl
    link_flags="$LDFLAGS -B$root/deps/runtime/lib/ -static-libstdc++ -static-libgcc"
    toolchain=(-DATOMICS_FOUND=TRUE -DATOMICS_LIBRARIES="$DARWIN_LEGACY_CROSS_DEPS_ROOT/libatomic-$arch/lib/libatomic.a")
    ;;
  x86_64|arm64)
    mkdir -p "$root/build"
    llvm_ar=$(command -v llvm-ar-18 || command -v llvm-ar)
    llvm_ranlib=$(command -v llvm-ranlib-18 || command -v llvm-ranlib)
    toolchain=(-DCMAKE_AR="$llvm_ar" -DCMAKE_RANLIB="$llvm_ranlib")
    python3 "$repo_root/scripts/ci/fetch-tiger-sources.py" "$root" --td-only
    sdk=$TELEGRAM_PPC_SDK_ROOT
    deployment=10.5
    if [ "$arch" = arm64 ]; then
      sdk=$TELEGRAM_PPC_ARM64_SDK_ROOT
      deployment=11.0
    fi
    prefix=TELEGRAM_PPC_$upper
    cc=${prefix}_CC cxx=${prefix}_CXX ssl=${prefix}_OPENSSL_ROOT z=${prefix}_ZLIB_ROOT
    export CC=${!cc} CXX=${!cxx}
    openssl=${!ssl}
    zlib=${!z}
    CFLAGS=${CFLAGS:-}
    CXXFLAGS=${CXXFLAGS:-}
    link_flags=${LDFLAGS:-}
    ;;
  *) exit 2 ;;
esac
td_source=$(dirname "$root"/src/td-*/.sailplane-source)
test -f "$td_source/CMakeLists.txt"
if [ ! -f "$td_source/.patched" ]; then
  if [ "$arch" = ppc ]; then
    patch -d "$td_source" -p0 < "$repo_root/scripts/ci/patches/tdlib-ppc-bigendian.diff"
  fi
  patch -d "$td_source" -p0 < "$repo_root/scripts/ci/patches/tdlib-legacy-darwin-clocks.diff"
  touch "$td_source/.patched"
fi
if [ ! -f "$td_source/.generated" ]; then
  echo 'Generating TDLib sources'
  native_env=(env CC=/usr/bin/gcc CXX=/usr/bin/g++ CFLAGS= CXXFLAGS= LDFLAGS= PATH=/usr/bin:/bin)
  {
    "${native_env[@]}" cmake -S "$td_source" -B "$root/build/td-native" -DTD_GENERATE_SOURCE_FILES=ON -DCMAKE_BUILD_TYPE=Release
    "${native_env[@]}" cmake --build "$root/build/td-native" --target prepare_cross_compiling -- -j"$jobs"
  } > "$root/build/td-native.log" 2>&1
  touch "$td_source/.generated"
fi
if [ "$arch" = ppc ]; then
  grep -Fq 'storer.store_int(telegram_api::updatesTooLong::ID)' "$td_source/td/telegram/net/Session.cpp"
  PATH=/usr/bin:/bin /usr/bin/g++ -B/usr/bin/ -std=c++17 -D__BIG_ENDIAN__ -I"$td_source" -I"$td_source/tdutils" -I"$root/build/td-native/tdutils" \
    "$repo_root/tests/tdlib-refresh.cpp" -o "$root/build/test-refresh"
  "$root/build/test-refresh"
fi
# SQLCipher includes os/log.h even when its general logging is disabled.
if [ "$arch" != arm64 ]; then
  CFLAGS="$CFLAGS -DSQLCIPHER_OMIT_LOG_DEVICE"
fi
echo "Building $arch TDLib"

cmake -S "$td_source" -B "$root/build/td" -DCMAKE_SYSTEM_NAME=Darwin \
  -DCMAKE_C_COMPILER="$CC" -DCMAKE_CXX_COMPILER="$CXX" \
  -DCMAKE_OSX_SYSROOT="$sdk" -DCMAKE_OSX_DEPLOYMENT_TARGET="$deployment" \
  -DCMAKE_OSX_ARCHITECTURES="$arch" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="$CFLAGS" -DCMAKE_CXX_FLAGS="$CXXFLAGS" \
  -DCMAKE_SHARED_LINKER_FLAGS="$link_flags" -DCMAKE_EXE_LINKER_FLAGS="$link_flags" \
  -DZLIB_LIBRARY="$zlib/lib/libz.a" -DZLIB_INCLUDE_DIR="$zlib/include" \
  -DOPENSSL_SSL_LIBRARY="$openssl/lib/libssl.a" \
  -DOPENSSL_CRYPTO_LIBRARY="$openssl/lib/libcrypto.a" \
  -DOPENSSL_INCLUDE_DIR="$openssl/include" -DOPENSSL_USE_STATIC_LIBS=TRUE \
  "${toolchain[@]}" \
  -DTD_ENABLE_LTO=OFF -DTD_ENABLE_JNI=OFF -DTD_ENABLE_DOTNET=OFF > "$root/build/td-configure.log" 2>&1
if ! cmake --build "$root/build/td" --target tdjson -- -j"$jobs" > "$root/build/td.log" 2>&1; then
  grep -E -C 4 -m 10 'error:|Error [1-9]|undefined symbols|ranlib:|No such file' "$root/build/td.log" >&2 || true
  exit 1
fi
mkdir -p "$root/deps/tdlib/lib"
cp -L "$root/build/td/libtdjson.dylib" "$root/deps/tdlib/lib/libtdjson.dylib"
