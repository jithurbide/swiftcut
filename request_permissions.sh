#!/bin/bash

# Script to request permissions for Swiftcut daemon
# This must be run interactively to trigger macOS permission dialogs

set -e

echo "🔐 Requesting permissions for Swiftcut daemon..."
echo ""

DAEMON_PATH="/usr/local/bin/swiftcut-daemon"

if [ ! -f "$DAEMON_PATH" ]; then
    echo "❌ Error: Daemon not found at $DAEMON_PATH"
    echo "Please install the daemon first: ./install_daemon.sh"
    exit 1
fi

echo "⚠️  macOS will now ask for permissions."
echo "Please grant:"
echo "  - Accessibility (may already be granted)"
echo "  - Input Monitoring (this is the important one)"
echo ""
echo "Press Enter to continue..."
read -r

echo ""
echo "Step 1: Requesting Accessibility permission..."
echo "----------------------------------------"
# First request - should trigger Accessibility
"$DAEMON_PATH" --check-permissions 2>&1 || true

echo ""
echo "Step 2: Requesting Input Monitoring permission..."
echo "----------------------------------------"
# Second request - should trigger Input Monitoring
# This uses --request-permissions which creates and enables an event tap
"$DAEMON_PATH" --request-permissions 2>&1 || true

echo ""
echo "✅ Permission request completed!"
echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "📋 MANUAL PERMISSION SETUP (if automatic request didn't work)"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "If Input Monitoring permission was not requested automatically,"
echo "you can add it manually:"
echo ""
echo "1. Open System Settings (or System Preferences on older macOS)"
echo "2. Go to: Privacy & Security → Input Monitoring"
echo "3. Click the '+' button (or lock icon to unlock if needed)"
echo "4. Navigate to and select this exact path:"
echo ""
echo "   $DAEMON_PATH"
echo ""
echo "   Or use this command to open the folder:"
echo "   open /usr/local/bin"
echo ""
echo "5. Make sure 'swiftcut-daemon' is checked/enabled"
echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "✅ VERIFY PERMISSIONS"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "Please verify in System Settings:"
echo ""
echo "  System Settings → Privacy & Security → Accessibility"
echo "    → 'swiftcut-daemon' should be enabled"
echo "    → Path: $DAEMON_PATH"
echo ""
echo "  System Settings → Privacy & Security → Input Monitoring"
echo "    → 'swiftcut-daemon' should be enabled"
echo "    → Path: $DAEMON_PATH"
echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "🚀 START DAEMON"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "Once permissions are granted, start the daemon:"
echo "  launchctl load ~/Library/LaunchAgents/ch.baitosoft.swiftcut.plist"
echo ""
echo "Or restart if already running:"
echo "  launchctl unload ~/Library/LaunchAgents/ch.baitosoft.swiftcut.plist"
echo "  launchctl load ~/Library/LaunchAgents/ch.baitosoft.swiftcut.plist"

