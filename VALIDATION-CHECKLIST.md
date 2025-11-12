# Validation Checklist

Run these checks locally on your app machine (no Homebrew needed).

## ✅ Framework Embedding Verification

### 1. Check App Bundle Contents

After archiving your app, verify the framework is embedded:

```bash
# Navigate to your archived app
cd ~/Library/Developer/Xcode/Archives/YYYY-MM-DD/YourApp.xcarchive/Products/Applications/

# List frameworks
ls -la "YourApp.app/Contents/Frameworks/"
```

**Expected output:**
- Should show `NMSSHXC.framework` (or similar name)
- Framework should be a directory (not a symlink)

### 2. Verify with otool

Check that your app binary links to the embedded framework:

```bash
otool -L "YourApp.app/Contents/MacOS/YourApp" | grep -i nmssh
```

**Expected output:**
```
@rpath/NMSSHXC.framework/Versions/A/NMSSHXC (compatibility version 1.0.0, current version 1.0.0)
```

### 3. Check Framework Structure

Verify the framework contains the expected architectures:

```bash
file "YourApp.app/Contents/Frameworks/NMSSHXC.framework/NMSSHXC"
```

**Expected output:**
```
Mach-O universal binary with 2 architectures: [arm64: Mach-O 64-bit dynamically linked shared library] [x86_64: Mach-O 64-bit dynamically linked shared library]
```

## ✅ Launch Test

### 1. Build and Archive

1. Open your Xcode project
2. Product → Archive
3. Wait for archive to complete

### 2. Export

1. Window → Organizer
2. Select your archive
3. Distribute App
4. Choose "App Store Connect" or "Developer ID"
5. Complete export

### 3. Launch and Monitor

1. Launch the exported app
2. Open Console.app (Applications → Utilities → Console)
3. Filter for your app name
4. Check for any "image not found" or "dyld" errors

**Expected:** No errors related to NMSSH or libssh2

## ✅ Sample Code Test

Create a test file in your app project:

### File: `SSHTest.swift`

```swift
import Foundation
import NMSSH

class SSHTester {
    func testConnection() {
        // Replace with your test server details
        guard let session = NMSSHSession(host: "example.com", andUsername: "user") else {
            print("❌ Failed to create session")
            return
        }
        
        print("🔌 Connecting...")
        session.connect()
        
        guard session.isConnected else {
            print("❌ Failed to connect")
            return
        }
        print("✅ Connected")
        
        // Authenticate with private key
        let keyPath = "/path/to/your/private/key"
        print("🔑 Authenticating with key: \(keyPath)")
        session.authenticateByPrivateKey(keyPath, andPassword: nil)
        
        guard session.isAuthorized else {
            print("❌ Failed to authenticate")
            session.disconnect()
            return
        }
        print("✅ Authenticated")
        
        // Execute command with timeout
        print("📝 Executing: uname -a")
        do {
            var error: NSError?
            let result = try session.channel.execute("uname -a", error: &error, timeout: 10)
            if let error = error {
                print("❌ Command error: \(error)")
            } else {
                print("✅ Command output: \(result ?? "nil")")
            }
        } catch {
            print("❌ Command exception: \(error)")
        }
        
        // Local port forward: 127.0.0.1:3307 → remote:3306
        print("🔀 Setting up port forward: 127.0.0.1:3307 → remote:3306")
        do {
            try session.channel.startLocalPortForward(toHost: "127.0.0.1", port: 3307, forwardingToHost: "127.0.0.1", forwardingToPort: 3306)
            print("✅ Port forward established")
            
            // Test the port forward (optional)
            // You can test by connecting to 127.0.0.1:3307 from another process
            
        } catch {
            print("❌ Port forward failed: \(error)")
        }
        
        session.disconnect()
        print("🔌 Disconnected")
    }
}
```

### Usage

```swift
let tester = SSHTester()
tester.testConnection()
```

### Expected Results

- ✅ Session created
- ✅ Connection established
- ✅ Authentication successful
- ✅ Command executed with output
- ✅ Port forward established (if applicable)

## ✅ Code Signing Verification

### 1. Check Framework Signature

```bash
codesign -dv --verbose=4 "YourApp.app/Contents/Frameworks/NMSSHXC.framework"
```

**Expected:** Should show valid signature (or "adhoc" for development)

### 2. Check App Signature

```bash
codesign -dv --verbose=4 "YourApp.app"
```

**Expected:** Should show valid signature with your team ID

### 3. Verify Notarization (if applicable)

```bash
spctl -a -vv "YourApp.app"
```

**Expected:** "accepted" or "source=Developer ID"

## ✅ Architecture Verification

### Check Universal Binary

```bash
lipo -info "YourApp.app/Contents/Frameworks/NMSSHXC.framework/NMSSHXC"
```

**Expected output:**
```
Architectures in the fat file: NMSSHXC are: arm64 x86_64
```

## ✅ Runtime Dependency Check

### Check for External Dependencies

```bash
otool -L "YourApp.app/Contents/Frameworks/NMSSHXC.framework/NMSSHXC" | grep -v "@rpath\|@loader_path\|/System"
```

**Expected:** 
- No libssh2 entries (if statically linked)
- Or libssh2 entries pointing to embedded libssh2XC (if using separate framework)

### If libssh2 is dynamically linked:

```bash
otool -L "YourApp.app/Contents/Frameworks/NMSSHXC.framework/NMSSHXC" | grep libssh2
```

**Action required:**
- If this shows a system path (e.g., `/usr/local/lib/libssh2.dylib`), you need to:
  1. Rebuild with static libssh2, OR
  2. Add libssh2XC as a separate binaryTarget

## ✅ Xcode Integration Check

### 1. Package Dependencies

1. Open your Xcode project
2. File → Package Dependencies
3. Verify your package is listed
4. Check version/tag matches your release

### 2. Target Dependencies

1. Select your app target
2. Build Phases → Dependencies
3. Verify `NMSSHXC` is listed

### 3. Link Binary With Libraries

1. Build Phases → Link Binary With Libraries
2. Verify `NMSSHXC` is listed

### 4. Embed Frameworks

1. Build Phases → Embed Frameworks
2. Verify `NMSSHXC.framework` is listed
3. Verify "Code Sign On Copy" is checked
4. Verify "Remove Headers On Copy" is unchecked (or as needed)

## ✅ Build Log Check

### Check for Warnings

1. Build your project
2. Review build log for:
   - ✅ No "framework not found" errors
   - ✅ No "symbol not found" errors
   - ⚠️ Warnings are acceptable (review individually)

## Quick Validation Script

Save this as `validate.sh` in your app project root:

```bash
#!/bin/bash

APP_PATH="$1"

if [ -z "$APP_PATH" ]; then
    echo "Usage: ./validate.sh /path/to/YourApp.app"
    exit 1
fi

echo "🔍 Validating: $APP_PATH"
echo ""

echo "📦 Checking frameworks..."
ls -la "$APP_PATH/Contents/Frameworks/" | grep -i nmssh && echo "✅ NMSSH framework found" || echo "❌ NMSSH framework NOT found"

echo ""
echo "🔗 Checking linked libraries..."
otool -L "$APP_PATH/Contents/MacOS/$(basename "$APP_PATH" .app)" | grep -i nmssh && echo "✅ NMSSH linked" || echo "❌ NMSSH NOT linked"

echo ""
echo "🏗️ Checking architectures..."
lipo -info "$APP_PATH/Contents/Frameworks/NMSSHXC.framework/NMSSHXC" 2>/dev/null && echo "✅ Architectures verified" || echo "❌ Architecture check failed"

echo ""
echo "✍️ Checking code signature..."
codesign -dv "$APP_PATH" 2>&1 | grep -q "valid" && echo "✅ Code signature valid" || echo "❌ Code signature invalid"

echo ""
echo "✅ Validation complete"
```

Usage:
```bash
chmod +x validate.sh
./validate.sh ~/Library/Developer/Xcode/Archives/.../YourApp.app
```

