> [!IMPORTANT]
> **Crossaint is an unofficial fork of [Vorssaint](https://github.com/vorssaint/vorssaint-utils) that also runs on macOS 13 Ventura and on Intel Macs.**
> It is not made, endorsed or supported by the Vorssaint project, and it carries its own
> name, icon and app ID as Vorssaint's [trademark policy](https://github.com/vorssaint/vorssaint-utils/blob/main/TRADEMARKS.md)
> asks of forks. Please report problems here, not to Vorssaint. See [what differs on macOS 13](#what-differs-in-this-fork).

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/crossaint-logo-dark.png">
    <img src="docs/assets/readme/crossaint-logo.png" width="200" alt="Crossaint logo, a croissant">
  </picture>
</p>

<h1 align="center">Crossaint</h1>

<p align="center">
  One menu bar icon doing the job of a dozen paid Mac apps, now on macOS 13 too.<br>
  Free, open source, and local-first.
</p>

<p align="center">
  <a href="#install"><strong>Install</strong></a> ·
  <a href="#everything-it-does">Features</a> ·
  <a href="#private-by-default">Privacy</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/Just-Rice/vorssaint-utils-macos13/releases">Releases</a>
</p>

<p align="center">
  <a href="https://github.com/Just-Rice/vorssaint-utils-macos13/releases/latest"><img src="https://img.shields.io/github/v/release/Just-Rice/vorssaint-utils-macos13?label=release&color=c8823a" alt="Latest release"></a>
  <a href="#what-you-need"><img src="https://img.shields.io/badge/macOS-13%2B%20Apple%20Silicon%20%26%20Intel-black" alt="macOS 13 and newer, Apple Silicon and Intel"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0--or--later-blue" alt="License GPL 3.0 or later"></a>
</p>

<p align="center">
  <img src="docs/assets/readme/panel-mixer.png" width="196" alt="Volume mixer with per app sliders, one app boosted past 100 percent">
  <img src="docs/assets/readme/panel-system.png" width="196" alt="System tab with temperatures, usage graphs and memory pressure">
  <img src="docs/assets/readme/panel-controls.png" width="196" alt="Window controls with the app switcher and Dock features">
  <img src="docs/assets/readme/panel-utilities.png" width="196" alt="Utilities with cleaner, Homebrew, media tools and clipboard">
</p>

Per app volume, a real system monitor, a better app switcher, window snapping, Dock previews, clipboard history, text snippets, a file shelf, an uninstaller. The utilities Mac users usually buy one by one, together behind a single menu bar icon, with no account, no telemetry and no subscription.

## Install only what you use

Choose individual features or start with a preset. Uninstalled features stop loading and disappear from the interface; reinstalling restores their settings. Setup asks only for the permissions your choices need.

<p align="center">
  <img src="docs/assets/readme/features-hub.png" width="720" alt="The Features hub in Settings, installing and uninstalling whole features">
</p>

Reorder or hide panel sections, choose a compact layout, and export settings to another Mac. The app supports more than a dozen languages.

## Everything it does

### Sound

- **Volume mixer.** Set volume per app, boost quiet audio past 100%, and pin or reorder favorites. No audio driver required.
- **Per app output.** Play music through speakers while a call uses your headset.
- **Output switcher.** Switch audio outputs with a shortcut and lower the volume when headphones disconnect.
- **Microphone tools.** Choose a preferred input, adjust its level on supported devices, and mute all microphones with one shortcut.
- **Music app blocker.** Prevent unwanted Music launches after detected playback-button presses. Requires Accessibility.

### Know what your Mac is doing

- **System monitor.** CPU, GPU, memory, temperatures, battery health and power use, with history graphs and a view of energy-hungry apps.
- **Fan Control (beta).** Set manual fan speeds or temperature curves and monitor live RPM.
- **Menu bar readouts.** Put your chosen readings, usage bars, battery time or fan speed directly in the menu bar.
- **Network.** See live traffic, session totals and your local IP address, or run a speed test.
- **Alerts.** Get notified about sustained CPU load, high temperatures, memory pressure, low disk space or low battery.

### Windows and the Dock

- **App switcher.** Switch between apps and windows with live previews, search and display filters. A simpler mode works without screen capture.
- **Window layout.** Snap windows into layouts, move them between displays and restore earlier positions using shortcuts, screen edges or modifier-drag gestures.
- **Dock Preview.** Hover over Dock icons to preview windows across desktops. Switch, close, move or snap them from the preview.
- **Dock clicks.** Click an active app's Dock icon to minimize, hide or cycle through its windows.
- **Maximize windows.** Use the green button to fill the screen without creating another Space.
- **Fixed Space order.** Keep Spaces in the order you set instead of rearranging them by recent use. Turning it off restores your previous setting.
- **Quit on close.** Quit selected apps when their last window closes.
- **Quit and close protection.** Prevent accidental ⌘Q or ⌘W with a hold, double press or extra modifier, per app.

<p align="center">
  <img src="docs/assets/readme/quit-protection-hold.png" width="300" alt="The hold-to-confirm prompt showing progress below the Command-Q quit shortcut hint">
</p>

<p align="center">
  <img src="docs/assets/readme/window-switcher.gif" width="540" alt="The window switcher showing live thumbnails of open windows">
</p>

### Keyboard and mouse

- **Text snippets.** Expand short triggers into text with clipboard, date and time variables, or insert snippets from a searchable menu.
- **Smooth scrolling.** Give your mouse wheel a fluid glide with adjustable speed and response.
- **Pointer acceleration.** Disable mouse acceleration and restore your previous setting when turned off.
- **Linear scrolling.** Make every mouse wheel notch scroll the same number of lines, however fast the wheel spins.
- **Focus follows mouse.** Bring the window under the pointer forward after an adjustable pause.
- **Scroll direction.** Invert vertical and horizontal mouse scrolling independently of the trackpad.
- **Scroll sideways while holding a key.** Turn vertical wheel movement into horizontal scrolling while holding a chosen key.
- **Side buttons.** Use mouse Back and Forward buttons in Finder, browsers and compatible apps.
- **Mouse button shortcuts.** Assign keys to extra buttons and side wheels, or use button-drag gestures for Spaces and Mission Control.
- **Middle click.** Turn a three-finger trackpad press into a middle click.
- **Apps to leave alone.** Exclude chosen apps from mouse enhancements.
- **Extra click filter.** Ignore accidental rapid clicks from worn mouse buttons without delaying normal clicks.
- **Key debounce.** Filter repeated letters caused by a worn keyboard.
- **Super key.** Use Caps Lock or a right-side modifier as a shortcut combination, with a separate tap action and app exclusions.
- **Keyboard shortcuts.** Manage feature shortcuts in one place, including optional takeover of supported macOS shortcuts while a feature is active.

### Clipboard, files and links

- **Clipboard history.** Search local text, image and file history, pin favorites, preview entries and paste with shortcuts.
- **Auto clear clipboard.** Clear the system clipboard after a delay, sleep or lock, while keeping saved history.
- **Paste as plain text.** Paste without formatting while preserving the original clipboard content.
- **Shelf.** Park files, text and links near your cursor while dragging, then drop or share them later.
- **Finder shortcuts.** Move files with ⌘X and ⌘V, rename with F2, or paste copied images as PNG files.
- **Clean URL.** Remove tracking parameters from links, manually or automatically.
- **Disk image installer.** Install an app from a mounted disk image and eject it, with optional download cleanup.

### Everyday tools

- **Dynamic Island.** Keep music, notifications, calendars, timers, downloads and everyday controls around the camera cutout, or a simulated one on other Macs. Customize sections and shortcuts, with optional lyrics, a live equalizer, camera preview and file tools.
- **AI agents.** Follow Claude, Codex, OpenCode and GitHub Copilot in the Dynamic Island: plan limits and when they reset where available, tokens, API value, models, projects and live work, with a notice when a long task finishes. Codex's banked resets can be used from there too. Copilot uses local CLI/app session logs; its token totals update when shutdown metrics arrive, and aggregate API-value estimates use base rates.
- **Command Bar.** Search apps, windows, files, clipboard history, snippets and app menu commands from one field. Calculate, convert units, find emoji or run saved scripts.
- **Quick panel.** Open a floating palette of favorite tools with ⌃⌘V.
- **Quick toggles.** Switch appearance, hide desktop icons, eject disks, empty the Trash, lock the screen and more.
- **Radial menu.** Open a customizable wheel of apps, files, shortcuts and tools around the pointer, with profiles and submenus.
- **Scratchpad.** Keep autosaved notes in tabs, with Markdown preview and export, in a floating window or Dynamic Island.
- **Cleaning Mode.** Lock keyboard input while cleaning, with a black screen or a small visible indicator.

### Capture and create

- **Screen capture.** Switch between screenshots, recording, text recognition and color picking in one selector with a pixel magnifier.
- **Screenshot.** Capture an area, window, screen or scrolling page. Annotate, crop, redact, add backgrounds and watermarks, pin captures, send them through the Share menu or share an expiring link.
- **Screen recording.** Record with separate system-audio and microphone tracks. Trim, cut, add automatic zooms, blur private details and export video or GIFs, or share an expiring link.
- **Camera preview.** Check your camera in a floating mirror or Dynamic Island before a call.
- **Copy text from screen.** Recognize text offline from any screen area, or read a QR code.
- **Color picker.** Copy a screen color as HEX, RGB, HSL or SwiftUI code.
- **Media tools.** Compress and edit videos, batch-convert images, add watermarks, make GIFs and extract text, all locally.

### App management

- **App updates.** Check store apps, package-managed apps and supported developer feeds in one list. Install managed updates together or open an app's own updater.
- **Cleaner.** Remove caches, logs and app leftovers, manually or on a schedule.
- **Messaging downloads.** Review, organize or move messaging downloads to the Trash using retention rules.
- **Uninstaller.** Remove apps and review their related caches, preferences and helpers before moving them to the Trash.
- **Homebrew manager.** Search, install and remove formulae and casks without opening a terminal.
- **Port manager.** Find processes listening on network ports and stop them with Kill Process when installed.

### Energy and display

- **Keep awake.** Keep your Mac working on a timer, with the lid closed, or while selected apps, power or external displays are present.
- **Displays.** Control individual displays and brightness, with hardware control where supported, half or quarter steps for the brightness keys, optional extra dimming below a monitor's minimum, and software dimming as a fallback.
- **Extra brightness.** Use a MacBook Pro XDR display's HDR headroom to go beyond its normal maximum brightness.
- **Bluetooth on sleep.** Disconnect Bluetooth during sleep and restore it on wake only if Crossaint turned it off.

## Install

**The easy way.** Open Terminal and paste this one line:

```sh
curl -fsSL https://github.com/Just-Rice/vorssaint-utils-macos13/releases/latest/download/install.sh | bash
```

It downloads the newest release, puts Crossaint in Applications, clears the
download flag that would make macOS block it, and opens it. It may ask for your
Mac password if Applications needs it.

**Or with the disk image.**

1. Download `Crossaint-<version>.dmg` from the [latest release](https://github.com/Just-Rice/vorssaint-utils-macos13/releases/latest).
2. Open it and drag Crossaint into Applications.
3. The first time, open it the way macOS allows for apps from outside the App Store:
   - **macOS 13 or 14:** in Applications, right-click (or Control-click) Crossaint, choose **Open**, then **Open** again.
   - **macOS 15 or newer:** open it once, close the warning, then go to **System Settings › Privacy & Security**, scroll down and click **Open Anyway**.

After that it opens normally. Crossaint is signed ad hoc, not with an Apple Developer ID,
which is why macOS asks this once.

**Updating.** Run the same Terminal line again. Crossaint will tell you when a new
release is out, but its built-in installer only accepts Vorssaint's signed builds, so
use the Terminal line (or a new disk image) to install it.

## Uninstall

Quit Crossaint and drag it from Applications to the Trash. To also remove its settings
and permissions, run this from a copy of this repository:

```sh
./Tools/uninstall.sh
```

## Private by default

Crossaint is local-first, with no account, analytics or tracking. The network is touched only by things you can see: update checks, the speed test, Homebrew actions, optional online lyric lookup, temporary screenshot or recording links and feedback you explicitly send. The full story is in the [privacy notes](docs/PRIVACY.md).

Permissions get the same treatment. Every one is optional, the app explains each in plain words, shows which features actually use it, and even tells you when a permission you granted is no longer needed by anything, with a shortcut to revoke it.

<p align="center">
  <img src="docs/assets/readme/permissions.png" width="720" alt="The Permissions page showing what each permission does, which features use it, and an unused permission warning">
</p>

See the [permissions guide](docs/PERMISSIONS.md) for which features need access and what remains available without it.

## What you need

- A Mac with Apple Silicon or Intel
- macOS 13 Ventura or newer

### What differs in this fork

The code is Vorssaint's, renamed to Crossaint with its own croissant icon and app ID
(`io.github.justrice.crossaint`), so it can sit next to the original without sharing
settings or permissions. Every call that needs macOS 14 has a macOS 13 stand-in, and
nothing else changes on macOS 14 and newer. On macOS 13:

- **Per app volume and the live music bars are unavailable.** They rest on audio
  taps that macOS only gained in 14.4, as in the original.
- Screenshots and window previews are taken from a one-frame capture stream instead
  of the macOS 14 screenshot call.
- Symbol animations, the island's blur swap and a few other flourishes fall back to
  plain fades or are skipped.
- The space and arrow keys do nothing in two small controls (the uninstaller's
  checkboxes and the keep-awake time wheel); click or scroll them instead.
- The app looks for updates in this fork's releases, never the original's, whose
  builds would not open on macOS 13. Install an update with the Terminal line under
  [Install](#install); the built-in installer only accepts Vorssaint's signed builds.

This fork has been built and its test suite run on a newer macOS. **It has not been
run on a real macOS 13 or Intel Mac yet**, so expect rough edges there, above all in
the hardware readings (temperatures, fans), which were written for Apple Silicon.

Ready-made builds for Apple Silicon and Intel are on the [releases page](https://github.com/Just-Rice/vorssaint-utils-macos13/releases);
see [Install](#install).

### Build it yourself

```sh
git clone https://github.com/Just-Rice/vorssaint-utils-macos13.git
cd vorssaint-utils-macos13
./build.sh                  # build/stage/Crossaint.app, for Apple Silicon and Intel
./build.sh --dev            # build the separate Developer variant
./build.sh --dev --install  # install and launch it
```

`VORSSAINT_ARCHS="arm64" ./build.sh` (or `"x86_64"`) builds for one processor only, in half the time.

Xcode Command Line Tools are the only requirement. The [contributing guide](CONTRIBUTING.md) covers the layout and conventions. Vorssaint's name, icon and look are covered by its [TRADEMARKS.md](TRADEMARKS.md), which is why this fork is called Crossaint and has its own icon and app ID.

## When something misbehaves

See [troubleshooting](docs/TROUBLESHOOTING.md) for launch problems, permissions and missing previews, or [support](SUPPORT.md) for help.

## Documentation

- [Privacy](docs/PRIVACY.md), what does and does not leave your Mac
- [Permissions](docs/PERMISSIONS.md), every macOS permission in plain words
- [Troubleshooting](docs/TROUBLESHOOTING.md), the common fixes
- [Contributing](CONTRIBUTING.md), build, layout and conventions
- [Support](SUPPORT.md), where to get help
- [Security](SECURITY.md), how to report a vulnerability

## Community

Bug reports and ideas for this fork go in its [issues](https://github.com/Just-Rice/vorssaint-utils-macos13/issues). Crossaint is built on
[Vorssaint](https://github.com/vorssaint/vorssaint-utils) by its maintainer; if you like it, consider
[supporting the original](https://buymeacoffee.com/vorssaint).

## Acknowledgements

- Based on [Vorssaint](https://github.com/vorssaint/vorssaint-utils) by [@vorssaint](https://x.com/vorssaint); its original app icon was designed by [@divisionseven](https://github.com/divisionseven)

## License

[GPL 3.0 or later](LICENSE), copyright 2026 Vorssaint, with this fork's changes under the same license.
The license covers the source code; Vorssaint's name, logo and look are covered separately in
[TRADEMARKS.md](TRADEMARKS.md), and Crossaint does not use them.
