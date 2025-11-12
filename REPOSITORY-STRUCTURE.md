# Repository Structure

```
ssh-libs/
├── Cartfile                          # NMSSH dependency specification
├── README.md                         # Main documentation and instructions
├── SPM-Package-Snippet.swift         # Ready-to-paste SPM binaryTarget snippet
├── VALIDATION-CHECKLIST.md          # Local validation steps (no Homebrew needed)
├── LICENSE-NOTES.md                 # App Store license requirements
├── REPOSITORY-STRUCTURE.md          # This file
├── .gitignore                       # Git ignore rules
├── scripts/
│   ├── build.sh                     # Main build script (Carthage → XCFramework)
│   └── build-libssh2.sh            # Optional libssh2 builder (if needed)
└── dist/                            # Build outputs (gitignored)
    ├── NMSSH.xcframework/          # Built framework (after running build.sh)
    ├── NMSSH.xcframework.zip       # Zipped framework for SPM
    └── NMSSH.checksum.txt          # SHA256 checksum for Package.swift
```

## File Descriptions

### Core Files

- **Cartfile**: Pins NMSSH to a specific version/fork for Carthage
- **README.md**: Complete step-by-step instructions for building, publishing, and consuming
- **SPM-Package-Snippet.swift**: Copy-paste snippet with placeholders for your Package.swift

### Scripts

- **scripts/build.sh**: 
  - Verifies prerequisites (xcodebuild, carthage)
  - Runs `carthage bootstrap --use-xcframeworks --platform macOS`
  - Packages XCFramework into zip
  - Computes SHA256 checksum
  - Checks for libssh2 dependencies

- **scripts/build-libssh2.sh** (Optional):
  - Downloads and builds libssh2 statically
  - Creates libssh2.xcframework for macOS (arm64/x86_64)
  - Packages and computes checksum
  - Use if NMSSH requires separate libssh2 dependency

### Documentation

- **VALIDATION-CHECKLIST.md**: 
  - Framework embedding verification
  - Launch tests
  - Sample code examples
  - Code signing checks
  - Architecture verification

- **LICENSE-NOTES.md**:
  - App Store license requirements
  - Example implementations (SwiftUI/AppKit)
  - Encryption compliance statement

## Quick Start

1. **Build:**
   ```bash
   ./scripts/build.sh
   ```

2. **Get checksum:**
   ```bash
   cat dist/NMSSH.checksum.txt
   ```

3. **Tag and release:**
   ```bash
   git tag v1.0.0-ssh
   git push origin v1.0.0-ssh
   # Then create GitHub Release and upload dist/NMSSH.xcframework.zip
   ```

4. **Use in app:**
   - Copy snippet from `SPM-Package-Snippet.swift`
   - Replace placeholders in your `Package.swift`
   - Add to Xcode project

## Build Outputs

After running `./scripts/build.sh`, the `dist/` directory contains:

- `NMSSH.xcframework/` - The built framework
- `NMSSH.xcframework.zip` - Zipped for GitHub Release
- `NMSSH.checksum.txt` - SHA256 checksum for SPM

If you also run `./scripts/build-libssh2.sh`:

- `libssh2.xcframework/`
- `libssh2.xcframework.zip`
- `libssh2.checksum.txt`

## Next Steps

1. Read `README.md` for complete instructions
2. Run `./scripts/build.sh` to build
3. Follow validation checklist in `VALIDATION-CHECKLIST.md`
4. Review `LICENSE-NOTES.md` for App Store requirements

