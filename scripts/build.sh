#!/bin/bash
# NMSSH Builder Script
# Builds NMSSH.xcframework using Carthage and packages it for SPM consumption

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
    
    # Check for xcodebuild
    if ! command -v xcodebuild &> /dev/null; then
        log_error "xcodebuild not found. Please install Xcode Command Line Tools:"
        log_error "  xcode-select --install"
        exit 1
    fi
    
    # Check for carthage
    if ! command -v carthage &> /dev/null; then
        log_error "Carthage not found. Please install it:"
        log_error "  brew install carthage"
        log_error "  Or download from: https://github.com/Carthage/Carthage/releases"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
    log_info "  xcodebuild: $(xcodebuild -version | head -n 1)"
    log_info "  carthage: $(carthage version)"
}

# Clean previous builds
clean_build() {
    log_info "Cleaning previous builds..."
    rm -rf "$DIST_DIR"
    mkdir -p "$DIST_DIR"
    log_success "Clean complete"
}

# Build with Carthage
build_carthage() {
    log_info "Building NMSSH with Carthage..."
    cd "$REPO_ROOT"
    
    log_info "Running: carthage bootstrap --use-xcframeworks --platform macOS"
    carthage bootstrap --use-xcframeworks --platform macOS
    
    log_success "Carthage build complete"
}

# Find and package XCFramework
package_framework() {
    log_info "Locating XCFramework..."
    
    # Carthage typically outputs to Carthage/Build/NMSSH.xcframework
    FRAMEWORK_PATH="$REPO_ROOT/Carthage/Build/NMSSH.xcframework"
    
    if [ ! -d "$FRAMEWORK_PATH" ]; then
        log_error "NMSSH.xcframework not found at: $FRAMEWORK_PATH"
        log_info "Searching for XCFrameworks..."
        find "$REPO_ROOT/Carthage/Build" -name "*.xcframework" -type d | while read -r fw; do
            log_info "  Found: $fw"
        done
        exit 1
    fi
    
    log_success "Found framework at: $FRAMEWORK_PATH"
    
    # Verify architectures
    log_info "Verifying architectures..."
    ARCHS=$(xcodebuild -framework "$FRAMEWORK_PATH" -sdk macosx -showBuildSettings 2>/dev/null | grep -i "architectures" | head -n 1 || echo "")
    log_info "Framework architectures: $ARCHS"
    
    # Check for arm64 and x86_64 in the framework
    if [ -d "$FRAMEWORK_PATH/macos-arm64" ] || [ -d "$FRAMEWORK_PATH/macos-x86_64" ]; then
        log_success "Framework contains macOS slices"
    else
        log_warning "Framework structure may be different. Checking contents..."
        ls -la "$FRAMEWORK_PATH"
    fi
    
    # Copy to dist
    log_info "Copying framework to dist/..."
    cp -R "$FRAMEWORK_PATH" "$DIST_DIR/"
    log_success "Framework copied"
    
    # Create zip
    log_info "Creating zip archive..."
    cd "$DIST_DIR"
    zip -r "NMSSH.xcframework.zip" "NMSSH.xcframework" > /dev/null
    cd "$REPO_ROOT"
    
    ZIP_PATH="$DIST_DIR/NMSSH.xcframework.zip"
    ZIP_SIZE=$(du -h "$ZIP_PATH" | cut -f1)
    log_success "Created: $ZIP_PATH ($ZIP_SIZE)"
    
    # Compute checksum
    log_info "Computing SHA256 checksum..."
    CHECKSUM=$(swift package compute-checksum "$ZIP_PATH" 2>/dev/null || shasum -a 256 "$ZIP_PATH" | cut -d' ' -f1)
    log_success "Checksum: $CHECKSUM"
    
    # Save checksum to file
    echo "$CHECKSUM" > "$DIST_DIR/NMSSH.checksum.txt"
    log_info "Checksum saved to: $DIST_DIR/NMSSH.checksum.txt"
    
    echo ""
    log_success "=========================================="
    log_success "Build Complete!"
    log_success "=========================================="
    echo ""
    log_info "Next steps:"
    echo "  1. Review the framework: $DIST_DIR/NMSSH.xcframework"
    echo "  2. Verify the zip: $ZIP_PATH"
    echo "  3. Checksum for SPM: $CHECKSUM"
    echo ""
    log_info "To publish to GitHub:"
    echo "  1. Tag your release: git tag v1.0.0-ssh"
    echo "  2. Push tag: git push origin v1.0.0-ssh"
    echo "  3. Create GitHub Release and upload: $ZIP_PATH"
    echo "  4. Use this URL in Package.swift:"
    echo "     https://github.com/darinj96/ssh-libs/releases/download/v1.0.0-ssh/NMSSH.xcframework.zip"
    echo ""
}

# Check for libssh2 dependency
check_libssh2() {
    log_info "Checking for libssh2 dependency..."
    
    FRAMEWORK_BINARY="$DIST_DIR/NMSSH.xcframework/macos-arm64/NMSSH.framework/NMSSH"
    if [ -f "$FRAMEWORK_BINARY" ]; then
        log_info "Checking linked libraries in arm64 binary..."
        if otool -L "$FRAMEWORK_BINARY" | grep -q "libssh2"; then
            log_warning "libssh2 is dynamically linked. You may need to:"
            log_warning "  - Option A: Rebuild with static libssh2 (see scripts/build-libssh2.sh)"
            log_warning "  - Option B: Build libssh2.xcframework separately and add as second binaryTarget"
        else
            log_success "No external libssh2 dependency detected (likely statically linked)"
        fi
    else
        # Try x86_64
        FRAMEWORK_BINARY="$DIST_DIR/NMSSH.xcframework/macos-x86_64/NMSSH.framework/NMSSH"
        if [ -f "$FRAMEWORK_BINARY" ]; then
            log_info "Checking linked libraries in x86_64 binary..."
            if otool -L "$FRAMEWORK_BINARY" | grep -q "libssh2"; then
                log_warning "libssh2 is dynamically linked. You may need to:"
                log_warning "  - Option A: Rebuild with static libssh2 (see scripts/build-libssh2.sh)"
                log_warning "  - Option B: Build libssh2.xcframework separately and add as second binaryTarget"
            else
                log_success "No external libssh2 dependency detected (likely statically linked)"
            fi
        fi
    fi
}

# Main execution
main() {
    log_info "=========================================="
    log_info "NMSSH Builder Script"
    log_info "=========================================="
    echo ""
    
    check_prerequisites
    clean_build
    build_carthage
    package_framework
    check_libssh2
    
    log_success "All done!"
}

main "$@"

