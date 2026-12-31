#!/usr/bin/env bash
set -euo pipefail

# Builds Telegram TinyASR (Apache-2.0 from GitHub, NOT crates.io) as a static
# library (libtinyasr.a) for Android arm64-v8a and copies it + C headers into
# android/app/src/main/cpp/ for CMake JNI linking.
#
# Prerequisites:
#   - Rust toolchain (rustup) with target: aarch64-linux-android
#   - cargo install cargo-ndk
#   - ANDROID_NDK_HOME set

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${ROOT_DIR}/native/tinyasr"
CPP_DIR="${ROOT_DIR}/android/app/src/main/cpp"
PREBUILT_DIR="${CPP_DIR}/prebuilt/arm64-v8a"
INCLUDE_DIR="${CPP_DIR}/include"

if ! command -v cargo-ndk >/dev/null 2>&1; then
  echo "error: cargo-ndk is required. Install with: cargo install cargo-ndk" >&2
  exit 1
fi

if [ -z "${ANDROID_NDK_HOME:-}" ]; then
  echo "error: ANDROID_NDK_HOME must be set to your Android NDK path." >&2
  exit 1
fi

if [ ! -d "${BUILD_DIR}" ]; then
  echo "Cloning dkaraush/tinyasr (Apache-2.0)..."
  mkdir -p "${ROOT_DIR}/native"
  git clone --depth 1 https://github.com/dkaraush/tinyasr.git "${BUILD_DIR}"
fi

rustup target add aarch64-linux-android

echo "Building libtinyasr.a for arm64-v8a (API 24+)..."
(
  cd "${BUILD_DIR}"
  cargo ndk \
    -t arm64-v8a \
    --platform 24 \
    build --release --features c-api
)

mkdir -p "${PREBUILT_DIR}" "${INCLUDE_DIR}"
cp "${BUILD_DIR}/target/aarch64-linux-android/release/libtinyasr.a" "${PREBUILT_DIR}/libtinyasr.a"
cp "${BUILD_DIR}/include/tinyasr.h" "${INCLUDE_DIR}/tinyasr.h"
cp "${BUILD_DIR}/include/tinylid.h" "${INCLUDE_DIR}/tinylid.h"

ls -lh "${PREBUILT_DIR}/libtinyasr.a"
echo "Done! Staged libtinyasr.a and headers in ${CPP_DIR}"
