# NMSSH Builder Repository

A self-contained builder repository that uses Carthage to produce `NMSSH.xcframework` for macOS (arm64/x86_64), packages it for Swift Package Manager `binaryTarget` consumption, and provides step-by-step instructions for publishing to GitHub Releases and consuming via SPM in your app.

## Overview

This repository:
- ✅ Builds NMSSH using Carthage with XCFramework output
- ✅ Packages the framework for SPM binaryTarget consumption
- ✅ Provides automated build scripts with checksum computation
- ✅ Includes optional libssh2 builder if needed
- ✅ App Store-safe (no runtime Homebrew dependencies)
- ✅ Supports macOS arm64 and x86_64 architectures

## Prerequisites

**Only needed in this builder repository** (not in your app project):

1. **Xcode Command Line Tools**
   ```bash
   xcode-select --install
   ```

2. **Carthage**
   ```bash
   brew install carthage
   ```
   Or download from: https://github.com/Carthage/Carthage/releases

3. **Swift** (for checksum computation)
   - Included with Xcode

## Quick Start

### 1. Install Carthage

```bash
brew install carthage
```

### 2. Run the Build

```bash
cd ssh-libs
chmod +x scripts/build.sh
./scripts/build.sh
```

The script will:
- Verify prerequisites
- Run `carthage bootstrap --use-xcframeworks --platform macOS`
- Package `NMSSH.xcframework` into `dist/NMSSH.xcframework.zip`
- Compute and display the SHA256 checksum

### 3. Compute Checksum (if needed)

If the script didn't compute it automatically:

```bash
swift package compute-checksum dist/NMSSH.xcframework.zip
```

Save this checksum for use in your `Package.swift`.

### 4. Publish to GitHub Release

#### Tag your release:

```bash
git tag v1.0.0-ssh
git push origin v1.0.0-ssh
```

#### Create GitHub Release:

1. Go to: `https://github.com/darinj96/ssh-libs/releases/new`
2. Select tag: `v1.0.0-ssh`
3. Release title: `v1.0.0-ssh`
4. Upload: `dist/NMSSH.xcframework.zip`
5. Publish release

The download URL will be:
```
https://github.com/darinj96/ssh-libs/releases/download/v1.0.0-ssh/NMSSH.xcframework.zip
```

### 5. Add to Your App's Package.swift

Copy the snippet below into your app's `Package.swift` and replace the placeholders:

```swift
// Replace these placeholders:
// TAG → Release tag (e.g., v1.0.0-ssh)
// CHECKSUM_NMSSH → SHA256 checksum from step 3

.binaryTarget(
    name: "NMSSHXC",
    url: "https://github.com/darinj96/ssh-libs/releases/download/TAG/NMSSH.xcframework.zip",
    checksum: "CHECKSUM_NMSSH"
),
```

**Complete example:**

```swift
// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "YourApp",
    platforms: [
        .macOS(.v10_13)
    ],
    products: [
        .library(
            name: "YourApp",
            targets: ["YourApp"]
        ),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "YourApp",
            dependencies: ["NMSSHXC"]
        ),
        .binaryTarget(
            name: "NMSSHXC",
            url: "https://github.com/darinj96/ssh-libs/releases/download/v1.0.0-ssh/NMSSH.xcframework.zip",
            checksum: "CHECKSUM_NMSSH"
        ),
    ]
)
```

### 6. Verify in Xcode

1. Open your Xcode project
2. File → Add Package Dependencies...
3. Enter your package repository URL
4. Select the version/tag
5. Add `NMSSHXC` to your target's dependencies
6. Build and verify:
   - Check "Frameworks, Libraries, and Embedded Content" in target settings
   - Confirm `NMSSHXC` is listed and set to "Embed & Sign"

## Validation Checklist

Run these checks locally (no Homebrew needed on the app machine):

### ✅ Framework Embedding

1. **Check app bundle contents:**
   ```bash
   # After archiving your app
   ls -la "YourApp.app/Contents/Frameworks/"
   ```
   Should show `NMSSHXC.framework` (or similar)

2. **Verify with otool:**
   ```bash
   otool -L "YourApp.app/Contents/MacOS/YourApp" | grep NMSSH
   ```
   Should show the embedded framework path

### ✅ Launch Test

1. Build and archive your app
2. Export for App Store or Developer ID
3. Launch the app
4. Verify no "image not found" errors in Console.app

### ✅ Sample Code Test

Create a test file `SSHTest.swift`:

```swift
import NMSSH

class SSHTester {
    func testConnection() {
        guard let session = NMSSHSession(host: "example.com", andUsername: "user") else {
            print("Failed to create session")
            return
        }
        
        // Connect
        session.connect()
        guard session.isConnected else {
            print("Failed to connect")
            return
        }
        
        // Authenticate with private key
        let keyPath = "/path/to/your/private/key"
        session.authenticateByPrivateKey(keyPath, andPassword: nil)
        
        guard session.isAuthorized else {
            print("Failed to authenticate")
            return
        }
        
        // Execute command
        do {
            let result = try session.channel.execute("uname -a", error: nil, timeout: 10)
            print("Command output: \(result ?? "nil")")
        } catch {
            print("Command failed: \(error)")
        }
        
        // Local port forward: 127.0.0.1:3307 → remote:3306
        do {
            try session.channel.startLocalPortForward(toHost: "127.0.0.1", port: 3307, forwardingToHost: "127.0.0.1", forwardingToPort: 3306)
            print("Port forward established")
        } catch {
            print("Port forward failed: \(error)")
        }
        
        session.disconnect()
    }
}
```

## Troubleshooting

### "image not found" / "dyld: Library not loaded"

**Cause:** Missing embedded framework or missing libssh2 dependency.

**Solutions:**

1. **Check framework embedding:**
   - Xcode → Target → General → "Frameworks, Libraries, and Embedded Content"
   - Ensure `NMSSHXC` is set to "Embed & Sign"

2. **Check for libssh2 dependency:**
   ```bash
   otool -L "YourApp.app/Contents/Frameworks/NMSSHXC.framework/NMSSHXC" | grep libssh2
   ```
   - If libssh2 appears, you need to either:
     - **Option A:** Rebuild NMSSH with static libssh2 (see [libssh2 Builder](#libssh2-builder-optional))
     - **Option B:** Build libssh2.xcframework separately and add as second binaryTarget

### Xcode Update Breaks Carthage Build

**Solution:**
1. Re-run the builder script: `./scripts/build.sh`
2. Compute new checksum
3. Create new GitHub Release with updated tag
4. Update `Package.swift` with new URL and checksum

### Duplicate Symbols

**Cause:** Multiple crypto/libssh2 backends linked.

**Solutions:**
1. Confirm only one crypto backend is linked (check `otool -L`)
2. Clean DerivedData: `rm -rf ~/Library/Developer/Xcode/DerivedData`
3. Remove stale embedded framework copies from app bundle
4. Rebuild from scratch

### Code Signing Issues

**Expected behavior:**
- SPM embeds the framework
- Xcode signs the framework during archive
- Verify in Organizer → Archives → YourApp → Show in Finder → Show Package Contents

**If signing fails:**
- Check "Automatically manage signing" is enabled
- Verify your Developer ID or App Store certificate is valid
- Ensure framework is set to "Embed & Sign" (not "Do Not Embed")

### Carthage Build Fails

**Common issues:**
1. **Xcode version mismatch:** Update Carthage or Xcode
2. **Missing dependencies:** Check `Cartfile` for correct version
3. **Network issues:** Carthage needs to download dependencies

**Debug:**
```bash
carthage bootstrap --use-xcframeworks --platform macOS --verbose
```

## libssh2 Builder (Optional)

If NMSSH requires a separate libssh2 dependency (detected by the build script), you have two options:

### Option A: Static Linking (Preferred)

Rebuild NMSSH with static libssh2 so no extra runtime dependency is needed. This requires modifying NMSSH's build configuration.

### Option B: Separate libssh2.xcframework

Build libssh2 separately:

```bash
chmod +x scripts/build-libssh2.sh
./scripts/build-libssh2.sh
```

This creates `dist/libssh2.xcframework.zip` with its own checksum.

**Updated Package.swift snippet (with both frameworks):**

```swift
.binaryTarget(
    name: "NMSSHXC",
    url: "https://github.com/darinj96/ssh-libs/releases/download/TAG/NMSSH.xcframework.zip",
    checksum: "CHECKSUM_NMSSH"
),
.binaryTarget(
    name: "libssh2XC",
    url: "https://github.com/darinj96/ssh-libs/releases/download/TAG/libssh2.xcframework.zip",
    checksum: "CHECKSUM_LIBSSH2"
),
```

And update your target dependencies:

```swift
.target(
    name: "YourApp",
    dependencies: ["NMSSHXC", "libssh2XC"]
),
```

## App Store Considerations

### Encryption Compliance

When submitting to the App Store, you may be asked about encryption usage. Use this statement:

> **"Uses standard SSH (libssh2) encryption; no custom cryptography."**

This indicates you're using standard, well-known encryption libraries, not custom cryptographic implementations.

### Code Signing & Notarization

**Expected workflow:**
1. SPM downloads and embeds the XCFramework
2. Xcode signs the framework during archive (if "Embed & Sign" is set)
3. Archive is notarized automatically (if configured)
4. Verify in Organizer → Archives → YourApp → Distribute App

**Verification:**
```bash
# Check code signature
codesign -dv --verbose=4 "YourApp.app"

# Check notarization (if applicable)
spctl -a -vv "YourApp.app"
```

## License Notes

**Important:** Include the following licenses in your app's "About → Licenses" section:

### NMSSH License
NMSSH is licensed under the MIT License. Include the full license text from: https://github.com/nmssh/NMSSH

### libssh2 License
libssh2 is licensed under a BSD-style license. Include the full license text from: https://github.com/libssh2/libssh2/blob/master/COPYING

**Example format:**
```
SSH Libraries
-------------
This app uses NMSSH and libssh2 for SSH connectivity.
See individual license files for details.
```

## Repository Structure

```
ssh-libs/
├── Cartfile                 # NMSSH dependency specification
├── README.md               # This file
├── scripts/
│   ├── build.sh            # Main build script
│   └── build-libssh2.sh   # Optional libssh2 builder
└── dist/                   # Build outputs (gitignored)
    ├── NMSSH.xcframework/
    ├── NMSSH.xcframework.zip
    └── NMSSH.checksum.txt
```

## Precise Commands Reference

### Building
```bash
./scripts/build.sh
```

### Zipping (manual)
```bash
cd dist
zip -r NMSSH.xcframework.zip NMSSH.xcframework
```

### Computing Checksum
```bash
swift package compute-checksum dist/NMSSH.xcframework.zip
```

### Tagging and Publishing
```bash
# Tag
git tag v1.0.0-ssh
git push origin v1.0.0-ssh

# Then create GitHub Release via web UI or GitHub CLI:
gh release create v1.0.0-ssh dist/NMSSH.xcframework.zip --title "v1.0.0-ssh"
```

## Support

For issues with:
- **NMSSH itself:** https://github.com/nmssh/NMSSH
- **Carthage:** https://github.com/Carthage/Carthage
- **This builder:** Open an issue in this repository

---

**Note:** This builder repository uses Carthage only for building. Your app project uses SPM only—no CocoaPods or Carthage dependencies in the app.

