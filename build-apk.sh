#!/bin/bash
# Flutter APK Build Script for Dholera User & Admin Standalone Apps
# Strictly local build script (no remote uploads or deployments)

set -e

echo "=========================================="
echo "Dholera Platform - Standalone APK Builder"
echo "=========================================="
echo ""

if ! command -v flutter &> /dev/null; then
    echo "Flutter not installed"
    exit 1
fi

BUILD_TYPE="${1:-release}"
TARGET_ARG="${2:-all}"
CLEAN_FLAG="${3:-}"

if [ "$BUILD_TYPE" != "debug" ] && [ "$BUILD_TYPE" != "release" ]; then
    echo "Usage: $0 [debug|release] [user|admin|all] [--clean]"
    exit 1
fi

if [ "$2" == "--clean" ] || [ "$CLEAN_FLAG" == "--clean" ]; then
    echo "Cleaning previous builds..."
    flutter clean
    if [ "$2" == "--clean" ]; then
        TARGET_ARG="all"
    fi
fi

echo "Getting dependencies..."
flutter pub get
echo ""

build_target() {
    local flavor="$1"
    local entry="$2"
    local label="$3"
    echo "Building $label ($flavor / $entry / $BUILD_TYPE)..."
    if [ "$BUILD_TYPE" = "debug" ]; then
        flutter build apk --debug --flavor "$flavor" -t "$entry"
    else
        flutter build apk --release --flavor "$flavor" -t "$entry"
    fi
}

if [ "$TARGET_ARG" == "user" ] || [ "$TARGET_ARG" == "all" ]; then
    build_target "userProd" "lib/main_user.dart" "Dholera Smart City (User)"
fi

if [ "$TARGET_ARG" == "admin" ] || [ "$TARGET_ARG" == "all" ]; then
    build_target "adminProd" "lib/main_admin.dart" "Dholera Admin Console"
fi

echo ""
echo "Local APK outputs (under build/app/outputs/flutter-apk/):"
ls -lh build/app/outputs/flutter-apk/*.apk 2>/dev/null || true
