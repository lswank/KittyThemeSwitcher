#!/usr/bin/env python3
"""
Kitty theme daemon - monitors macOS appearance and switches themes instantly
Uses lightweight polling (0.5s interval) for near-instant response with minimal battery impact
"""

import sys
import os
import subprocess
import time

# Import the theme switcher
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from switch_theme import is_dark_mode, switch_kitty_theme

def main():
    """Monitor appearance and switch themes when it changes"""
    print("Starting Kitty theme daemon (polling mode)...", flush=True)

    # Track the current state
    current_dark_mode = is_dark_mode()
    print(f"Initial mode: {'dark' if current_dark_mode else 'light'}", flush=True)

    # Run initial theme switch to sync state
    try:
        switch_kitty_theme()
    except Exception as e:
        print(f"Initial theme switch failed: {e}", file=sys.stderr, flush=True)

    # Poll for changes every 0.5 seconds
    # This is lightweight (just reads a defaults value) and gives <0.5s response time
    while True:
        try:
            new_dark_mode = is_dark_mode()

            # Check if appearance changed
            if new_dark_mode != current_dark_mode:
                print(f"Appearance changed: {'light' if current_dark_mode else 'dark'} -> {'dark' if new_dark_mode else 'light'}", flush=True)
                current_dark_mode = new_dark_mode

                try:
                    switch_kitty_theme()
                except Exception as e:
                    print(f"Theme switch failed: {e}", file=sys.stderr, flush=True)

            # Sleep for 0.5 seconds (gives sub-second response time)
            time.sleep(0.5)

        except KeyboardInterrupt:
            print("\nStopping theme daemon...", flush=True)
            sys.exit(0)
        except Exception as e:
            print(f"Error in main loop: {e}", file=sys.stderr, flush=True)
            time.sleep(1)  # Sleep longer on error to avoid spam

if __name__ == '__main__':
    main()
