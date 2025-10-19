#!/bin/bash
#
# Kitty Theme Switcher - Installation Script
# Automatically installs theme switching for macOS Kitty terminal
#

set -e

KITTY_CONFIG_DIR="$HOME/.config/kitty"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

print_step() {
    echo -e "${BLUE}==>${NC} $1"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}!${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

install_theme_switcher() {
    echo "Installing Kitty Theme Switcher..."
    echo

    # Check if Kitty is installed
    if ! command -v kitty &> /dev/null; then
        print_error "Kitty is not installed. Please install Kitty first:"
        echo "  brew install --cask kitty"
        exit 1
    fi

    # Create kitty config directory if it doesn't exist
    print_step "Creating Kitty config directory..."
    mkdir -p "$KITTY_CONFIG_DIR"
    print_success "Config directory ready"

    # Backup existing kitty.conf if it exists
    if [ -f "$KITTY_CONFIG_DIR/kitty.conf" ]; then
        print_step "Backing up existing kitty.conf..."
        cp "$KITTY_CONFIG_DIR/kitty.conf" "$KITTY_CONFIG_DIR/kitty.conf.backup-$(date +%Y%m%d-%H%M%S)"
        print_success "Backup created"
    fi

    # Copy theme files
    print_step "Installing theme files..."
    cp "$SCRIPT_DIR/templates/solarized-dark.conf" "$KITTY_CONFIG_DIR/"
    cp "$SCRIPT_DIR/templates/solarized-light.conf" "$KITTY_CONFIG_DIR/"
    print_success "Theme files installed"

    # Copy Python scripts
    print_step "Installing theme daemon..."
    cp "$SCRIPT_DIR/src/switch_theme.py" "$KITTY_CONFIG_DIR/"
    cp "$SCRIPT_DIR/src/theme-daemon.py" "$KITTY_CONFIG_DIR/"
    chmod +x "$KITTY_CONFIG_DIR/theme-daemon.py"
    print_success "Daemon installed"

    # Update kitty.conf
    print_step "Updating kitty.conf..."

    # Check if remote control is already enabled
    if ! grep -q "allow_remote_control yes" "$KITTY_CONFIG_DIR/kitty.conf" 2>/dev/null; then
        cat >> "$KITTY_CONFIG_DIR/kitty.conf" << 'EOF'

# Kitty Theme Switcher - Auto theme switching
allow_remote_control yes
listen_on unix:/tmp/kitty
include solarized-dark.conf
EOF
        print_success "kitty.conf updated"
    else
        print_warning "Remote control already enabled in kitty.conf"
    fi

    # Install LaunchAgent
    print_step "Installing LaunchAgent..."
    mkdir -p "$LAUNCH_AGENTS_DIR"

    # Create LaunchAgent plist with correct paths
    cat > "$LAUNCH_AGENTS_DIR/com.kitty.theme-switcher.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.kitty.theme-switcher</string>

    <key>ProgramArguments</key>
    <array>
        <string>$KITTY_CONFIG_DIR/theme-daemon.py</string>
    </array>

    <key>KeepAlive</key>
    <true/>

    <key>RunAtLoad</key>
    <true/>

    <key>StandardOutPath</key>
    <string>/tmp/kitty-theme-switcher.log</string>

    <key>StandardErrorPath</key>
    <string>/tmp/kitty-theme-switcher-error.log</string>
</dict>
</plist>
EOF

    # Load the LaunchAgent
    launchctl unload "$LAUNCH_AGENTS_DIR/com.kitty.theme-switcher.plist" 2>/dev/null || true
    launchctl load "$LAUNCH_AGENTS_DIR/com.kitty.theme-switcher.plist"
    print_success "LaunchAgent installed and started"

    echo
    print_success "Installation complete!"
    echo
    echo "Next steps:"
    echo "  1. Restart Kitty to apply configuration"
    echo "  2. Toggle System Settings → Appearance to test"
    echo "  3. Check logs: tail -f /tmp/kitty-theme-switcher.log"
    echo
}

uninstall_theme_switcher() {
    echo "Uninstalling Kitty Theme Switcher..."
    echo

    # Stop and remove LaunchAgent
    print_step "Removing LaunchAgent..."
    launchctl unload "$LAUNCH_AGENTS_DIR/com.kitty.theme-switcher.plist" 2>/dev/null || true
    rm -f "$LAUNCH_AGENTS_DIR/com.kitty.theme-switcher.plist"
    print_success "LaunchAgent removed"

    # Remove scripts
    print_step "Removing theme switcher files..."
    rm -f "$KITTY_CONFIG_DIR/switch_theme.py"
    rm -f "$KITTY_CONFIG_DIR/theme-daemon.py"
    rm -f "$KITTY_CONFIG_DIR/solarized-dark.conf"
    rm -f "$KITTY_CONFIG_DIR/solarized-light.conf"
    print_success "Files removed"

    # Clean up logs
    print_step "Cleaning up logs..."
    rm -f /tmp/kitty-theme-switcher.log
    rm -f /tmp/kitty-theme-switcher-error.log
    print_success "Logs cleaned"

    echo
    print_success "Uninstall complete!"
    echo
    print_warning "Your kitty.conf was not modified. You may want to:"
    echo "  1. Remove 'allow_remote_control yes' if not needed"
    echo "  2. Remove 'listen_on unix:/tmp/kitty' if not needed"
    echo "  3. Remove 'include solarized-dark.conf' line"
    echo "  4. Restore from backup: kitty.conf.backup-*"
    echo
}

# Main script
case "${1:-install}" in
    install)
        install_theme_switcher
        ;;
    uninstall)
        uninstall_theme_switcher
        ;;
    *)
        echo "Usage: $0 {install|uninstall}"
        echo
        echo "  install   - Install Kitty Theme Switcher (default)"
        echo "  uninstall - Remove Kitty Theme Switcher"
        exit 1
        ;;
esac
