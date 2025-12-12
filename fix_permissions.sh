#!/bin/bash

# Script to fix permissions after daemon recompilation
set -e

echo "🔧 Fixing Swiftcut Daemon Permissions..."
echo ""

DAEMON_PATH="/usr/local/bin/swiftcut-daemon"
PLIST_PATH="$HOME/Library/LaunchAgents/ch.baitosoft.swiftcut.plist"

# Check if daemon exists
if [ ! -f "$DAEMON_PATH" ]; then
    echo "❌ Error: Daemon not found at $DAEMON_PATH"
    echo "   Please install the daemon first: ./install_daemon.sh"
    exit 1
fi

echo "📋 Steps to fix permissions:"
echo ""
echo "1. Open System Settings"
echo "2. Go to: Privacy & Security → Accessibility"
echo "   → Remove 'swiftcut-daemon' if present"
echo "   → Click '+' and add: $DAEMON_PATH"
echo ""
echo "3. Go to: Privacy & Security → Input Monitoring"
echo "   → Remove 'swiftcut-daemon' if present"
echo "   → Click '+' and add: $DAEMON_PATH"
echo ""
echo "4. After granting permissions, press Enter to restart the daemon..."
read

# Stop daemon
echo "🛑 Stopping daemon..."
launchctl unload "$PLIST_PATH" 2>/dev/null || true
sleep 1

# Start daemon
echo "🚀 Starting daemon..."
launchctl load "$PLIST_PATH" 2>/dev/null || true
sleep 2

# Check if daemon is running
if launchctl list ch.baitosoft.swiftcut 2>/dev/null | grep -q "PID"; then
    echo "✅ Daemon started successfully!"
    echo ""
    echo "Check logs: tail -f ~/Library/Application\\ Support/Swiftcut/swiftcut-daemon.log"
else
    echo "⚠️  Daemon may not have started. Check logs:"
    echo "   tail -20 ~/Library/Application\\ Support/Swiftcut/swiftcut-daemon.log"
fi

