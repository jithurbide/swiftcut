#!/bin/bash

# Script to install the GUI app to Applications

set -e

APP_NAME="SwiftcutGUI.app"
APP_DIR="$APP_NAME"
INSTALL_DIR="/Applications"

if [ ! -d "$APP_DIR" ]; then
    echo "❌ Error: $APP_DIR not found"
    echo "Please run ./build_gui.sh first to build the application"
    exit 1
fi

echo "📦 Installing $APP_NAME to $INSTALL_DIR..."

# Remove old version if it exists
if [ -d "$INSTALL_DIR/$APP_NAME" ]; then
    echo "Removing existing installation..."
    rm -rf "$INSTALL_DIR/$APP_NAME"
fi

# Copy to Applications
cp -r "$APP_DIR" "$INSTALL_DIR/"

echo "✅ Application installed to $INSTALL_DIR/$APP_NAME"
echo ""
echo "You can now:"
echo "1. Open it from Applications folder"
echo "2. Or run: open $INSTALL_DIR/$APP_NAME"
echo ""
echo "To add to Dock, drag it from Applications to the Dock"


