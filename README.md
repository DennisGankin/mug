# Mug

A one-click `caffeinate -d` for the macOS menu bar.

<img src="docs/icon.png" width="140" alt="Mug's menu bar icon: dimmed when off, solid when on">

Off on the left, on on the right.

- A dimmed cup means sleep is allowed; a solid cup means the display is being kept awake.
- Left click toggles. Right click (or control-click) opens a menu with "Launch at login" and "Quit Mug".
- It always starts off, and quitting releases the keep-awake assertion.

## Build

Requires macOS 13 or later and the Swift toolchain (Xcode or the Command Line Tools).

```bash
./build.sh run
```

This builds `build/Mug.app` and launches it. Move the app to `/Applications` before enabling "Launch at login".

## Notes

`Mug --on` starts with keep-awake active, and `Mug --render <file>` writes the icon preview above. `pmset -g assertions` lists the assertion while it is held.
