#!/bin/bash
# libssh2 Builder Script (Optional)
# Builds libssh2.xcframework statically for macOS (arm64/x86_64)
# Use this if NMSSH requires a separate libssh2 dependency

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DIST_DIR="$REPO_ROOT/dist"
BUILD_DIR="$REPO_ROOT/build-libssh2"
LIBSSH2_VERSION="1.11.0"

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check for cmake or configure
    if ! command -v cmake &> /dev/null && ! command -v configure &> /dev/null; then
        log_error "Neither cmake nor configure found. Installing cmake..."
        log_error "  brew install cmake"
        log_error "  Or download from: https://cmake.org/download/"
        exit 1
    fi
    
    if ! command -v xcodebuild &> /dev/null; then
        log_error "xcodebuild not found. Please install Xcode Command Line Tools:"
        log_error "  xcode-select --install"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Download libssh2
download_libssh2() {
    log_info "Downloading libssh2 ${LIBSSH2_VERSION}..."
    
    mkdir -p "$BUILD_DIR"
    cd "$BUILD_DIR"
    
    if [ ! -d "libssh2-${LIBSSH2_VERSION}" ]; then
        log_info "Downloading from GitHub releases..."
        curl -L "https://github.com/libssh2/libssh2/releases/download/libssh2-${LIBSSH2_VERSION}/libssh2-${LIBSSH2_VERSION}.tar.gz" -o "libssh2-${LIBSSH2_VERSION}.tar.gz"
        tar -xzf "libssh2-${LIBSSH2_VERSION}.tar.gz"
        log_success "Download complete"
    else
        log_info "libssh2 already downloaded"
    fi
}

# Build for a specific architecture
build_arch() {
    local arch=$1
    local sdk="macosx"
    local deployment_target="10.13"
    
    log_info "Building libssh2 for $arch..."
    
    cd "$BUILD_DIR/libssh2-${LIBSSH2_VERSION}"
    
    local build_dir="build-$arch"
    rm -rf "$build_dir"
    mkdir -p "$build_dir"
    cd "$build_dir"
    
    # Get SDK path
    local sdk_path=$(xcrun --sdk "$sdk" --show-sdk-path)
    
    # Configure with CMake
    if command -v cmake &> /dev/null; then
        log_info "Configuring with CMake..."
        cmake .. \
            -DCMAKE_OSX_ARCHITECTURES="$arch" \
            -DCMAKE_OSX_DEPLOYMENT_TARGET="$deployment_target" \
            -DCMAKE_OSX_SYSROOT="$sdk_path" \
            -DCMAKE_BUILD_TYPE=Release \
            -DBUILD_SHARED_LIBS=OFF \
            -DENABLE_ZLIB_COMPRESSION=ON \
            -DCMAKE_INSTALL_PREFIX="$BUILD_DIR/install-$arch"
        
        log_info "Building..."
        cmake --build . --config Release
        cmake --install .
        
        log_success "Built libssh2 for $arch"
    else
        log_error "CMake required for this build script"
        exit 1
    fi
}

# Create XCFramework
create_xcframework() {
    log_info "Creating libssh2.xcframework..."
    
    local framework_name="libssh2"
    local xcframework_path="$DIST_DIR/${framework_name}.xcframework"
    
    rm -rf "$xcframework_path"
    mkdir -p "$xcframework_path"
    
    # Create framework structure for each architecture
    for arch in arm64 x86_64; do
        log_info "Packaging $arch slice..."
        
        local install_dir="$BUILD_DIR/install-$arch"
        local lib_path="$install_dir/lib/libssh2.a"
        
        if [ ! -f "$lib_path" ]; then
            log_error "Library not found at: $lib_path"
            exit 1
        fi
        
        # Create framework structure
        local framework_dir="$xcframework_path/macos-$arch/${framework_name}.framework"
        mkdir -p "$framework_dir/Headers"
        
        # Copy library
        cp "$lib_path" "$framework_dir/${framework_name}"
        
        # Copy headers
        if [ -d "$install_dir/include/libssh2" ]; then
            cp -R "$install_dir/include/libssh2"/* "$framework_dir/Headers/"
        fi
        
        # Create Info.plist
        cat > "$framework_dir/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>${framework_name}</string>
    <key>CFBundleIdentifier</key>
    <string>com.libssh2.${framework_name}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${framework_name}</string>
    <key>CFBundlePackageType</key>
    <string>FMWK</string>
    <key>CFBundleShortVersionString</key>
    <string>${LIBSSH2_VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${LIBSSH2_VERSION}</string>
    <key>MinimumOSVersion</key>
    <string>10.13</string>
</dict>
</plist>
EOF
        
        # Create module map
        cat > "$framework_dir/Headers/module.modulemap" <<EOF
framework module ${framework_name} {
    umbrella header "libssh2.h"
    export *
    module * { export * }
}
EOF
        
        log_success "Packaged $arch slice"
    done
    
    # Create XCFramework Info.plist
    xcodebuild -create-xcframework \
        -framework "$xcframework_path/macos-arm64/${framework_name}.framework" \
        -framework "$xcframework_path/macos-x86_64/${framework_name}.framework" \
        -output "$xcframework_path"
    
    log_success "Created: $xcframework_path"
}

# Package and zip
package_framework() {
    log_info "Packaging libssh2.xcframework..."
    
    cd "$DIST_DIR"
    zip -r "libssh2.xcframework.zip" "libssh2.xcframework" > /dev/null
    
    ZIP_PATH="$DIST_DIR/libssh2.xcframework.zip"
    ZIP_SIZE=$(du -h "$ZIP_PATH" | cut -f1)
    log_success "Created: $ZIP_PATH ($ZIP_SIZE)"
    
    # Compute checksum
    log_info "Computing SHA256 checksum..."
    CHECKSUM=$(swift package compute-checksum "$ZIP_PATH" 2>/dev/null || shasum -a 256 "$ZIP_PATH" | cut -d' ' -f1)
    log_success "Checksum: $CHECKSUM"
    
    # Save checksum
    echo "$CHECKSUM" > "$DIST_DIR/libssh2.checksum.txt"
    log_info "Checksum saved to: $DIST_DIR/libssh2.checksum.txt"
}

# Main execution
main() {
    log_info "=========================================="
    log_info "libssh2 Builder Script"
    log_info "=========================================="
    echo ""
    
    check_prerequisites
    download_libssh2
    build_arch "arm64"
    build_arch "x86_64"
    create_xcframework
    package_framework
    
    log_success "=========================================="
    log_success "Build Complete!"
    log_success "=========================================="
    echo ""
    log_info "libssh2.xcframework.zip ready at: $DIST_DIR/libssh2.xcframework.zip"
    echo ""
}

main "$@"

