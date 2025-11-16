#!/bin/bash
set -e

# Script to build Chiaki Android APK using Docker

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
IMAGE_NAME="chiaki-android-builder"
BUILD_TYPE="${1:-debug}"  # debug or release

echo "========================================"
echo "Chiaki Android Docker Builder"
echo "========================================"
echo "Project root: $PROJECT_ROOT"
echo "Build type: $BUILD_TYPE"
echo ""

# Build Docker image
echo "Step 1: Building Docker image..."
docker build -t $IMAGE_NAME -f "$SCRIPT_DIR/Dockerfile.android" "$SCRIPT_DIR"

if [ $? -ne 0 ]; then
    echo "❌ Docker image build failed!"
    exit 1
fi

echo "✅ Docker image built successfully"
echo ""

# Initialize git submodules if needed
echo "Step 2: Initializing git submodules..."
cd "$PROJECT_ROOT"
git submodule update --init --recursive

if [ $? -ne 0 ]; then
    echo "⚠️  Warning: Git submodule initialization failed, continuing anyway..."
fi

echo ""

# Run build in Docker container
echo "Step 3: Building APK in Docker container..."
docker run --rm \
    -v "$PROJECT_ROOT:/workspace" \
    -w /workspace \
    $IMAGE_NAME \
    bash -c "
        set -e
        echo '📦 Initializing Git submodules...'
        git config --global --add safe.directory /workspace
        git submodule update --init --recursive || echo 'Warning: Some submodules may have failed'
        
        echo '📦 Starting Gradle build...'
        cd android
        chmod +x gradlew
        if [ '$BUILD_TYPE' = 'release' ]; then
            ./gradlew assembleRelease
        else
            ./gradlew assembleDebug
        fi
    "

if [ $? -ne 0 ]; then
    echo "❌ APK build failed!"
    exit 1
fi

echo ""
echo "✅ APK build completed successfully!"
echo ""

# Show APK location
if [ "$BUILD_TYPE" = "release" ]; then
    APK_PATH="$PROJECT_ROOT/android/app/build/outputs/apk/release/app-release.apk"
    APK_DIR="android/app/build/outputs/apk/release/"
else
    APK_PATH="$PROJECT_ROOT/android/app/build/outputs/apk/debug/app-debug.apk"
    APK_DIR="android/app/build/outputs/apk/debug/"
fi

echo "📱 APK Location:"
echo "   $APK_DIR"
echo ""

if [ -f "$APK_PATH" ]; then
    APK_SIZE=$(du -h "$APK_PATH" | cut -f1)
    echo "📦 APK Info:"
    echo "   Size: $APK_SIZE"
    echo "   Path: $(basename $APK_PATH)"
    echo ""
    echo "✅ You can now install this APK on your device!"
else
    echo "⚠️  APK file not found at expected location."
    echo "   Looking for APK files..."
    find "$PROJECT_ROOT/android/app/build/outputs/apk" -name "*.apk" 2>/dev/null || echo "   No APK files found."
fi

echo ""
echo "========================================"
echo "Build Complete!"
echo "========================================"

