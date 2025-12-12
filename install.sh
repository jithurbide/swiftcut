#!/bin/bash

# Installation script for Swiftcut
set -e

echo "🚀 Installing Swiftcut..."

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

# Build and install daemon using dedicated script
echo -e "${YELLOW}Building and installing daemon...${NC}"
./build_daemon.sh
./install_daemon.sh

echo -e "${GREEN}✅ Installation complete!${NC}"
echo ""
echo -e "${YELLOW}⚠️  Important:${NC}"
echo "1. Grant Accessibility permissions to swiftcut-daemon:"
echo "   System Settings → Privacy & Security → Accessibility"
echo ""
echo "2. Grant Input Monitoring permissions to swiftcut-daemon:"
echo "   System Settings → Privacy & Security → Input Monitoring"
echo ""
echo "3. Build the GUI app:"
echo "   ./build_gui.sh"
echo ""
echo "4. Install the GUI app (optional):"
echo "   cp -r SwiftcutGUI.app /Applications/"
echo ""
echo "To check daemon status:"
echo "  launchctl list | grep swiftcut"
echo ""
echo "To view logs:"
echo "  tail -f ~/Library/Application\\ Support/Swiftcut/swiftcut-daemon.log"

