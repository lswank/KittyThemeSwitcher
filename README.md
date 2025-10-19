# Kitty Theme Switcher

Automatic theme switching for [Kitty terminal](https://sw.kovidgoyal.net/kitty/) that follows macOS system appearance (light/dark mode).

## Features

- **Instant theme switching** - Responds to macOS appearance changes in < 0.5 seconds
- **Battery efficient** - Lightweight polling with minimal CPU usage
- **No dependencies** - Pure Python 3, works with standard macOS installation
- **Auto-start** - Runs automatically on login via LaunchAgent
- **Solarized themes included** - Dark and light Solarized color schemes

## Requirements

- macOS
- [Kitty terminal](https://sw.kovidgoyal.net/kitty/) (installed via Homebrew or official app)
- Python 3 (pre-installed on macOS)

## Installation

1. Clone this repository:
   ```bash
   git clone https://github.com/lswank/KittyThemeSwitcher.git
   cd KittyThemeSwitcher
   ```

2. Run the installation script:
   ```bash
   ./install.sh
   ```

3. Restart Kitty to apply the configuration

4. Test it by toggling **System Settings → Appearance** between Light and Dark

## What it Does

The installer:
- Copies theme files to `~/.config/kitty/`
- Installs the theme daemon to `~/.config/kitty/`
- Updates your `kitty.conf` to enable remote control and include theme files
- Sets up a LaunchAgent to auto-start the daemon on login
- Starts the daemon immediately

## How it Works

1. A lightweight Python daemon monitors macOS appearance settings (polls every 0.5s)
2. When appearance changes, it uses Kitty's remote control API to update colors
3. All running Kitty windows switch themes instantly without restart

## Why This Exists

Kitty is an excellent GPU-accelerated terminal with better battery efficiency than alternatives like iTerm2, but it lacks native automatic dark mode switching. When macOS switches between light and dark appearance, most apps adapt instantly - but terminal emulators typically don't.

Manual theme switching breaks the flow of work. You shouldn't need to remember to update your terminal theme when changing system appearance. This tool makes Kitty's themes behave like they're part of a native macOS app that respects system appearance preferences.

## Why Didn't You Just Submit a PR to Kitty

Yeah, I thought about that. After I did this. Whoops. Problem solved for me, though, so go for it and let me know.

## Design Decisions

### Polling vs Event-Driven Architecture

**Decision: 0.5-second polling loop**

I initially attempted to use macOS distributed notifications (`AppleInterfaceThemeChangedNotification`) via PyObjC for true event-driven switching. However, this approach had significant drawbacks:

- **Added dependency**: Requires PyObjC (blaaarrrrgggg, 600KB+ package)
- **Installation complexity**: PyObjC can have build issues on some systems
- **Minimal benefit**: Polling every 0.5s gives sub-second response time anyway

The polling approach is simpler, more reliable, and the performance difference is negligible. Reading a system preference value twice per second has totally un-measurable CPU impact on modern hardware.

### Why Not WatchPaths?

macOS LaunchAgents support `WatchPaths` to monitor file changes, which seems like a natural fit for monitoring `~/.GlobalPreferences.plist`. However, `WatchPaths` is heavily throttled by macOS (2-5 second delays) to prevent people from having a fun time. This creates noticeable lag when switching themes.

## Tradeoffs

### Polling Interval

**Current: 0.5 seconds**

- **Faster (0.1s)**: Near-instant response but 5x more checks (still negligible CPU usage)
- **Slower (2s)**: Barely noticeable delay, half the checks
- **Sweet spot (0.5s)**: Imperceptible delay, minimal overhead

The 0.5s interval was chosen because:
- Human perception of "instant" is ~100-200ms for feedback
- System appearance changes happen infrequently (typically once or twice per day unless you're a sociopath of some sort)
- Reading a boolean preference value is extremely lightweight

### Always-Running Daemon

The daemon runs continuously in the background rather than being triggered on-demand. This tradeoff:

**Pros:**
- Zero user intervention required
- Instant response when appearance changes
- Simple architecture

**Cons:**
- One additional process in the process list
- Continuous (but minimal) resource usage

**Impact:** On an M-series Mac, battery impact is not even measurable - modern CPUs spend more power keeping the screen backlight on for 1 second than running this daemon for a day.

## Alternatives Considered

### 1. Manual Theme Switching
**Approach:** Use shell aliases like `kitty-dark` and `kitty-light`

**Why not:**
- Manual
- Affects only new windows, not existing ones
- I hate it

### 2. macOS Shortcuts/Automator
**Approach:** Use Shortcuts.app to run a script when appearance changes

**Why not:**
- Shortcuts.app automation is unreliable for background tasks
- No built-in appearance change trigger
- I also hate it

### 3. Kitty Kitten Extension
**Approach:** Build a Kitty kitten (plugin) for theme switching

**Why not:**
- Kittens run inside Kitty, can't monitor system appearance from outside
- Would still need external daemon to trigger the kitten
- I also kinda hate it

## Performance & Efficiency

### CPU Usage
The daemon performs one operation every 0.5 seconds:
```bash
defaults read -g AppleInterfaceStyle
```

## Customization

### Using Different Themes

You can use any Kitty color scheme. Just replace the theme files in `~/.config/kitty/`:

```bash
# Create your own themes
vi ~/.config/kitty/my-dark-theme.conf
vi ~/.config/kitty/my-light-theme.conf

# Update the daemon to use them
vi ~/.config/kitty/switch_theme.py
# Change theme_name = 'solarized-dark.conf' to your theme name
```

### Adjusting Polling Interval

Edit `~/.config/kitty/theme-daemon.py` and change:
```python
time.sleep(0.5)  # Change to 1.0 for 1 second polling, etc.
```

## Uninstall

```bash
./install.sh uninstall
```

This will:
- Stop and remove the LaunchAgent
- Remove the daemon and theme files
- Restore your original `kitty.conf` (if backup exists)

Is it a dumb naming scheme? Yes. If you care, make a PR.

## Troubleshooting

**Theme doesn't switch:**
- Check daemon is running: `launchctl list | grep kitty`
- Check logs: `tail -f /tmp/kitty-theme-switcher.log`
- Verify Kitty remote control is enabled in `~/.config/kitty/kitty.conf`:
  ```
  allow_remote_control yes
  listen_on unix:/tmp/kitty
  ```

**Daemon won't start:**
- Check error log: `cat /tmp/kitty-theme-switcher-error.log`
- Manually test: `python3 ~/.config/kitty/theme-daemon.py`

## License

MIT License - see [LICENSE](LICENSE) file

## Attribution

Created by Lorenzo Swank. If you use this code, please provide attribution.

## Contributing

Pull requests welcome! Please maintain the existing code style and add tests for new features.
