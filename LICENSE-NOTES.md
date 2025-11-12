# License Notes for App Store Submission

## Required License Attribution

When submitting your app to the Mac App Store, you must include license information for all third-party libraries. This includes NMSSH and libssh2 (if used).

## Where to Include Licenses

Add a "Licenses" or "Third-Party Licenses" section in your app's About window or Settings screen.

**Example locations:**
- About → Licenses
- Help → Licenses
- Settings → About → Licenses

## License Texts

### NMSSH License (MIT)

Include the full MIT license text. The license can be found at:
- https://github.com/nmssh/NMSSH/blob/master/LICENSE

**Quick reference:**
```
NMSSH
Copyright (c) 2011-2013, Reading, Reading Ltd.
All rights reserved.

[Include full MIT license text here]
```

### libssh2 License (BSD-style)

If you use libssh2 (either bundled with NMSSH or as a separate framework), include its license:
- https://github.com/libssh2/libssh2/blob/master/COPYING

**Quick reference:**
```
libssh2
Copyright (c) 2004-2023 The libssh2 project and its contributors.
All rights reserved.

[Include full BSD-style license text here]
```

## Example Implementation

### SwiftUI Example

```swift
import SwiftUI

struct LicensesView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Third-Party Licenses")
                    .font(.title)
                    .padding()
                
                LicenseSection(title: "NMSSH", licenseText: nmsshLicenseText)
                LicenseSection(title: "libssh2", licenseText: libssh2LicenseText)
            }
            .padding()
        }
    }
}

struct LicenseSection: View {
    let title: String
    let licenseText: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(licenseText)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
        }
        .padding()
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(8)
    }
}
```

### AppKit Example

```swift
import AppKit

class LicensesWindowController: NSWindowController {
    @IBOutlet var textView: NSTextView!
    
    override func windowDidLoad() {
        super.windowDidLoad()
        
        let licenses = """
        SSH Libraries
        =============
        
        This app uses the following third-party libraries:
        
        NMSSH
        -----
        [Include full MIT license text]
        
        libssh2
        -------
        [Include full BSD-style license text]
        """
        
        textView.string = licenses
        textView.isEditable = false
    }
}
```

## App Store Connect Notes

When submitting to App Store Connect, you may be asked about encryption usage. Use this statement:

> **"Uses standard SSH (libssh2) encryption; no custom cryptography."**

This indicates compliance with export regulations for standard encryption libraries.

## Verification Checklist

- [ ] License text for NMSSH included in app
- [ ] License text for libssh2 included (if applicable)
- [ ] Licenses accessible from About window or Settings
- [ ] License text is readable and complete
- [ ] App Store Connect encryption statement prepared

