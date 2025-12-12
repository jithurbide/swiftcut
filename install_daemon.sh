#!/bin/bash

# Installation script for Swiftcut daemon
set -e

echo "🚀 Installing Swiftcut Daemon..."

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if running on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo -e "${RED}Error: This script is for macOS only${NC}"
    exit 1
fi

# Check if daemon is built
BUILD_DIR=".build/release"
DAEMON_BINARY="$BUILD_DIR/SwiftcutDaemon"
INSTALL_DIR="/usr/local/bin"

if [ ! -f "$DAEMON_BINARY" ]; then
    echo -e "${YELLOW}Daemon not built yet. Building now...${NC}"
    ./build_daemon.sh
fi

# Copy daemon to /usr/local/bin
echo -e "${YELLOW}Installing daemon to $INSTALL_DIR...${NC}"
sudo cp "$DAEMON_BINARY" "$INSTALL_DIR/swiftcut-daemon"
sudo chmod +x "$INSTALL_DIR/swiftcut-daemon"

# Copy LaunchAgent
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
PLIST_FILE="ch.baitosoft.swiftcut.plist"

echo -e "${YELLOW}Installing LaunchAgent...${NC}"
mkdir -p "$LAUNCH_AGENTS_DIR"

# Copy plist if it doesn't exist or update it
if [ ! -f "$LAUNCH_AGENTS_DIR/$PLIST_FILE" ]; then
    cp "Resources/$PLIST_FILE" "$LAUNCH_AGENTS_DIR/"
else
    echo -e "${YELLOW}LaunchAgent already exists, updating...${NC}"
    cp "Resources/$PLIST_FILE" "$LAUNCH_AGENTS_DIR/$PLIST_FILE.new"
    mv "$LAUNCH_AGENTS_DIR/$PLIST_FILE.new" "$LAUNCH_AGENTS_DIR/$PLIST_FILE"
fi

# Update plist with correct path
sed -i '' "s|/usr/local/bin/swiftcut-daemon|$INSTALL_DIR/swiftcut-daemon|g" "$LAUNCH_AGENTS_DIR/$PLIST_FILE"

# Create application support directory
APP_SUPPORT_DIR="$HOME/Library/Application Support/Swiftcut"
mkdir -p "$APP_SUPPORT_DIR"

# Copy default config if it doesn't exist
if [ ! -f "$APP_SUPPORT_DIR/config.json" ]; then
    echo -e "${YELLOW}Creating default configuration...${NC}"
    cp "Resources/default_config.json" "$APP_SUPPORT_DIR/config.json"
fi

# Unload existing LaunchAgent if running
echo -e "${YELLOW}Stopping existing daemon (if running)...${NC}"
launchctl unload "$LAUNCH_AGENTS_DIR/$PLIST_FILE" 2>/dev/null || true
sleep 1

# Note about permissions
echo -e "${YELLOW}⚠️  Permission Note:${NC}"
echo "macOS requires manual permission grant for CLI executables."
echo "After installation, run this to request permissions:"
echo "  ./request_permissions.sh"
echo ""
echo "Or grant permissions manually in System Settings:"
echo "  Privacy & Security → Accessibility"
echo "  Privacy & Security → Input Monitoring"
echo ""

# Load LaunchAgent
echo -e "${YELLOW}Loading daemon as LaunchAgent...${NC}"

# Load LaunchAgent
launchctl load "$LAUNCH_AGENTS_DIR/$PLIST_FILE"

# Wait a moment for daemon to start
sleep 2

# Check if daemon is running
if launchctl list | grep -q "ch.baitosoft.swiftcut"; then
    echo -e "${GREEN}✅ Daemon installed and started successfully!${NC}"
else
    echo -e "${RED}⚠️  Warning: Daemon may not have started.${NC}"
    echo -e "${YELLOW}This is likely because permissions were not granted.${NC}"
    echo ""
    echo "Please:"
    echo "  1. Open System Settings"
    echo "  2. Go to Privacy & Security"
    echo "  3. Enable 'swiftcut-daemon' in Accessibility"
    echo "  4. Enable 'swiftcut-daemon' in Input Monitoring"
    echo "  5. Then restart the daemon:"
    echo "     launchctl unload ~/Library/LaunchAgents/ch.baitosoft.swiftcut.plist"
    echo "     launchctl load ~/Library/LaunchAgents/ch.baitosoft.swiftcut.plist"
    echo ""
    echo "Check logs:"
    echo "  tail -f ~/Library/Application\\ Support/Swiftcut/swiftcut-daemon.log"
fi

echo ""
echo -e "${YELLOW}⚠️  Important: Grant Permissions${NC}"
echo ""
echo "The daemon requires two permissions:"
echo ""
echo "1. Accessibility:"
echo "   System Settings → Privacy & Security → Accessibility"
echo "   → Add: $INSTALL_DIR/swiftcut-daemon"
echo ""
echo "2. Input Monitoring (REQUIRED for keyboard shortcuts):"
echo "   System Settings → Privacy & Security → Input Monitoring"
echo "   → Add: $INSTALL_DIR/swiftcut-daemon"
echo ""
echo "To add manually:"
echo "  - Click the '+' button in the permission list"
echo "  - Navigate to: $INSTALL_DIR"
echo "  - Select: swiftcut-daemon"
echo ""
echo "Or run this script to request permissions:"
echo "  ./request_permissions.sh"
echo ""
echo "To check daemon status:"
echo "  launchctl list | grep swiftcut"
echo ""
echo "To view logs:"
echo "  tail -f ~/Library/Application\\ Support/Swiftcut/swiftcut-daemon.log"
echo ""
echo "To reload configuration:"
echo "  kill -USR1 \$(cat ~/Library/Application\\ Support/Swiftcut/daemon.pid)"

