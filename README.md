<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="assets/banner-dark-still.svg">
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: light)" srcset="assets/banner-light-still.svg">
  <source media="(prefers-color-scheme: dark)" srcset="assets/banner-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/banner-light.svg">
  <img src="assets/banner-light.svg" width="100%" alt="Background Pad">
</picture>

Keeps a controller driving Roblox on macOS while another app has focus. Roblox.app is not patched on disk; a small library is loaded only into sessions started through the launcher.

Roblox ignores gamepad input the moment its window stops being the active window, which makes a second monitor, chat window, or browser difficult to use with a controller in hand. Background Pad keeps the game window reporting itself as active and keeps GameController delivering events in the background.

## Requirements

- macOS 26 or later (the launcher uses `open --env`; tested on 27.2)
- Xcode Command Line Tools
- Roblox installed in `/Applications`
- An Xbox-compatible controller

## Install

```
git clone https://github.com/Vynzyx/roblox-background-pad.git
cd roblox-background-pad
./install.sh
```

This builds a small library, installs `Play Roblox` to `~/Applications`, and replaces Roblox's login item with it. Start the game from that app instead of the Roblox icon.

On first launch macOS may ask to allow `Play Roblox` under **System Settings > Privacy & Security > App Management**. That is needed because the launcher re-signs Roblox after updates; approve it once.

Use `./install.sh --no-login-item` to leave login items untouched.

## Usage

Open `Play Roblox` and start a game. The controller keeps working while you click, type, or scroll in another app. Keyboard and mouse stay with the focused app.

- If Roblox is already running without the library, the launcher restarts it.
- Website Play links go to the running game, so keep using the same window.
- Minimizing still pauses input; keep the window visible.

## How it works

The bundle contains two parts:

- `src/launcher`: starts Roblox with `DYLD_INSERT_LIBRARIES`, restarts sessions started without the library, and re-signs Roblox ad hoc when the installed build is hardened. Roblox 0.750 and later use the hardened runtime, which strips the variable and blocks unsigned libraries.
- `src/BackgroundPad.m`: makes the process treat its game window as active (`NSApplication.isActive`, `NSWindow.isKeyWindow`/`isMainWindow` for `RBXWindow`), drops the resign-active notifications, and sets `GCController.shouldMonitorBackgroundEvents`.

Only the code signature of `RobloxPlayer` is replaced; no game files or Lua are touched. Nothing is sent over the network.

## Updates

A Roblox update replaces the binary and its signature, so the launcher re-signs on the next start. Pre-approving the app in App Management keeps that silent.

## Limitations

- Controller input only; keyboard and mouse are not routed to the game.
- Minimized windows pause input, same as stock Roblox.
- It is third-party injection. Roblox can change its input handling at any time, and anti-cheat behavior is not guaranteed.
- Not affiliated with Roblox.

## Uninstall

```
./uninstall.sh
```

Removes the app and library and restores Roblox's login item.

## License

MIT
