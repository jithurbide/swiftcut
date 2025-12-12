#!/bin/bash

# Script to build the Swiftcut daemon

set -e

echo "🔨 Building Swiftcut Daemon..."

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

# Build the daemon
echo -e "${YELLOW}Compiling daemon...${NC}"
swift build -c release --product SwiftcutDaemon

# Get the build directory
BUILD_DIR=".build/release"
DAEMON_BINARY="$BUILD_DIR/SwiftcutDaemon"

# Check if daemon binary exists
if [ ! -f "$DAEMON_BINARY" ]; then
    echo -e "${RED}Error: Daemon binary not found at $DAEMON_BINARY${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Daemon built successfully!${NC}"
echo ""
echo "Binary location: $DAEMON_BINARY"
echo ""
echo "⚠️  Important: macOS requires manual permission grant for CLI executables"
echo "After installation, you must:"
echo "  1. Run the daemon once manually OR"
echo "  2. Grant permissions manually in System Settings"
echo ""
echo "To install, run:"
echo "  ./install_daemon.sh"

