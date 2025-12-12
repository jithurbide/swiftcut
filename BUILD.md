# Build Instructions

## Option 1: Using Swift Package Manager (Recommended)

Swift Package Manager can build both targets:

```bash
# Build the daemon
swift build -c release --product SwiftcutDaemon

# The GUI requires Xcode (see Option 2)
```

## Option 2: Using Xcode

### Method A: Open Package.swift directly

1. Open Xcode
2. File → Open → Select `Package.swift`
3. Xcode will automatically recognize the package structure
4. Select the scheme you want to build:
   - `SwiftcutDaemon` for the CLI daemon
   - `SwiftcutGUI` for the macOS app

### Method B: Create a new Xcode project

1. Open Xcode
2. Create a new project → macOS → App
3. Name it "SwiftcutGUI"
4. Add the source files from `Sources/GUI/` to the app target
5. Add the source files from `Sources/Shared/` to a new framework target
6. Link the framework to both GUI and create a separate CLI target for the daemon

## Building the Daemon

```bash
swift build -c release --product SwiftcutDaemon
```

The binary will be at: `.build/release/SwiftcutDaemon`

## Building the GUI

The GUI must be built with Xcode as it requires:
- SwiftUI framework
- AppKit integration
- macOS app bundle structure

1. Open `Package.swift` in Xcode
2. Select the `SwiftcutGUI` scheme
3. Product → Build (⌘B)
4. Product → Run (⌘R) to test

## Installation

After building, use the installation script:

```bash
./install.sh
```

This will:
- Copy the daemon to `/usr/local/bin/swiftcut-daemon`
- Install the LaunchAgent
- Create the configuration directory
- Load the daemon

## Troubleshooting

### "Cannot find module 'Shared'"

Make sure both targets depend on the Shared target in Package.swift.

### "Event tap failed"

Grant Accessibility and Input Monitoring permissions in System Settings.

### "Permission denied" when installing

The install script requires sudo for copying to `/usr/local/bin`. Make sure you have admin privileges.

