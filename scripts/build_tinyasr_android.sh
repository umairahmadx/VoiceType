#!/usr/bin/env bash
set -euo pipefail

# Builds Telegram TinyASR (Apache-2.0 from GitHub, NOT crates.io) as a shared library
# for Android ABIs using cargo-ndk and copies outputs into jniLibs/.
#
# Prerequisites:
#   - Rust toolchain (rustup) with targets: aarch64-linux-android, armv7-linux-androideabi
#   - cargo install cargo-ndk
#   - Android NDK installed (ANDROID_NDK_HOME set)

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${ROOT_DIR}/native/tinyasr"
JNILIBS_DIR="${ROOT_DIR}/android/app/src/main/jniLibs"
INCLUDE_DIR="${ROOT_DIR}/native/include"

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

rustup target add aarch64-linux-android armv7-linux-androideabi

echo "Building libtinyasr.so for arm64-v8a and armeabi-v7a..."
(
  cd "${BUILD_DIR}"
  cargo ndk \
    -t arm64-v8a \
    -t armeabi-v7a \
    -o "${JNILIBS_DIR}" \
    build --release --features c-api
)

mkdir -p "${INCLUDE_DIR}"
cp "${BUILD_DIR}/include/tinyasr.h" "${INCLUDE_DIR}/tinyasr.h"
cp "${BUILD_DIR}/include/tinylid.h" "${INCLUDE_DIR}/tinylid.h"

echo "Done! Libraries copied to ${JNILIBS_DIR}"
echo "Headers copied to ${INCLUDE_DIR}"
echo ""
echo "Download individual language packs (~30-38 MiB each) from Hugging Face:"
echo "  hf download TelegramMessenger/TinyASR models/en-ru-uk.tzf.gz --local-dir ."
echo "  hf download TelegramMessenger/TinyASR models/silero_vad.onnx.gz --local-dir ."
echo "  hf download TelegramMessenger/TinyASR models/tinylid.bin.gz --local-dir ."
echo "  hf download TelegramMessenger/TinyASR models/tinypar.tpar.gz --local-dir ."
