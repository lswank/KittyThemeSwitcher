#!/usr/bin/env python3
"""
Kitty theme switcher for macOS dark/light mode
"""

import subprocess
import sys
import os
import glob
import stat

# Full path to kitty binary (homebrew install)
KITTY_BIN = '/opt/homebrew/bin/kitty'

def is_dark_mode():
    """Check if macOS is in dark mode"""
    try:
        result = subprocess.run(
            ['defaults', 'read', '-g', 'AppleInterfaceStyle'],
            capture_output=True,
            text=True
        )
        return result.returncode == 0 and 'Dark' in result.stdout
    except Exception:
        return False

def get_theme_path(is_dark):
    """Get the full path to the theme config file"""
    home = os.path.expanduser('~')
    theme_name = 'solarized-dark.conf' if is_dark else 'solarized-light.conf'
    return os.path.join(home, '.config', 'kitty', theme_name)

def find_kitty_socket():
    """Find the kitty socket file in /tmp"""
    # Kitty creates sockets like /tmp/kitty-<PID>
    candidates = glob.glob('/tmp/kitty-*')
    # Filter to only socket files (not regular files like logs)
    sockets = [s for s in candidates if stat.S_ISSOCK(os.stat(s).st_mode)]
    if not sockets:
        return None
    # Return the first socket found (usually only one running instance)
    return sockets[0]

def switch_kitty_theme():
    """Switch Kitty theme based on macOS appearance"""
    dark_mode = is_dark_mode()
    theme_path = get_theme_path(dark_mode)

    if not os.path.exists(theme_path):
        print(f"Error: Theme file not found: {theme_path}", file=sys.stderr)
        sys.exit(1)

    # Find kitty socket
    socket_path = find_kitty_socket()
    if not socket_path:
        print("Kitty is not running, skipping theme switch")
        sys.exit(0)

    # Parse the theme file and extract color settings
    colors = {}
    with open(theme_path, 'r') as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith('#'):
                parts = line.split()
                if len(parts) >= 2:
                    colors[parts[0]] = parts[1]

    # Build the command to set colors
    cmd = [KITTY_BIN, '@', '--to', f'unix:{socket_path}', 'set-colors', '--all']
    for key, value in colors.items():
        cmd.append(f'{key}={value}')

    try:
        result = subprocess.run(
            cmd,
            capture_output=True,
            text=True
        )
        mode = "dark" if dark_mode else "light"
        if result.returncode == 0:
            print(f"Switched Kitty to {mode} mode")
        else:
            print(f"Kitty command failed: {result.stderr}", file=sys.stderr)
            sys.exit(1)
    except FileNotFoundError:
        print(f"Error: kitty command not found at {KITTY_BIN}", file=sys.stderr)
        sys.exit(1)

if __name__ == '__main__':
    switch_kitty_theme()
