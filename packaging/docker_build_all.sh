#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLUTTER_DIR="${FLUTTER_DIR:-/home/kostya/.local/share/flutter}"
PUB_CACHE_DIR="${PUB_CACHE_DIR:-/home/kostya/.pub-cache}"
HOME_CACHE_DIR="/tmp/roboolymp_build_home"
mkdir -p "${HOME_CACHE_DIR}/.gradle" "${PROJECT_DIR}/dist"

UID_GID="$(id -u):$(id -g)"

echo "=== 1. Building Arch Linux x86_64 Release ==="
docker run --rm --network=host --user "${UID_GID}" \
  -v "${PROJECT_DIR}:/work:rw" \
  -v "${FLUTTER_DIR}:/flutter:rw" \
  -v "${PUB_CACHE_DIR}:/pub-cache:rw" \
  -v "${HOME_CACHE_DIR}:/home/builder:rw" \
  -e HOME=/home/builder \
  -e PUB_CACHE=/pub-cache \
  -e PATH="/flutter/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
  -w /work \
  roboolymp-arch-builder \
  bash -lc '
    git config --global --add safe.directory /flutter
    git config --global --add safe.directory /work
    flutter build linux --release
    rm -rf /tmp/arch_pkg && mkdir -p /tmp/arch_pkg/bundle
    cp -a build/linux/x64/release/bundle/. /tmp/arch_pkg/bundle/
    cp packaging/linux/install.sh packaging/linux/robo-olymp-theory.desktop packaging/linux/PKGBUILD /tmp/arch_pkg/
    tar -C /tmp/arch_pkg -czf dist/RoboOlympTheory-linux-x86_64.tar.gz .
    rm -rf /tmp/arch_pkg
    ldd build/linux/x64/release/bundle/robo_olymp_theory | head -n 30
  '

echo "=== 2. Building Android ARM64 APK Release ==="
docker run --rm --network=host --user "${UID_GID}" \
  -v "${PROJECT_DIR}:/work:rw" \
  -v "${FLUTTER_DIR}:/flutter:rw" \
  -v "${PUB_CACHE_DIR}:/pub-cache:rw" \
  -v "${HOME_CACHE_DIR}:/home/builder:rw" \
  -e HOME=/home/builder \
  -e GRADLE_USER_HOME=/home/builder/.gradle \
  -e PUB_CACHE=/pub-cache \
  -e ANDROID_HOME=/opt/android-sdk \
  -e ANDROID_SDK_ROOT=/opt/android-sdk \
  -e PATH="/flutter/bin:/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:/opt/java/openjdk/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
  -w /work \
  roboolymp-android-builder \
  bash -lc '
    git config --global --add safe.directory /flutter
    git config --global --add safe.directory /work
    flutter build apk --release --target-platform android-arm64
    cp build/app/outputs/flutter-apk/app-release.apk dist/RoboOlympTheory-android-arm64.apk
    aapt dump badging dist/RoboOlympTheory-android-arm64.apk 2>/dev/null || \
      /opt/android-sdk/build-tools/36.0.0/aapt2 dump badging dist/RoboOlympTheory-android-arm64.apk
  '

echo "=== Build outputs in ${PROJECT_DIR}/dist ==="
ls -lh "${PROJECT_DIR}/dist"
