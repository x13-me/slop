---
name: screenshot
description: Capture the screen on KDE Plasma using spectacle. Use when the user explicitly asks for a screenshot of the desktop, a specific window, or a region, or when visual inspection of the actual screen is needed.
metadata:
  opencode/autoinvoke: false
---

# Screenshot Capture (KDE Plasma)

All target systems run KDE Plasma, typically on Wayland. Use `spectacle`. Do
not reach for `scrot`, `gnome-screenshot`, or ImageMagick `import` — `import` is
an X11 tool and returns a blank or stale image under Wayland.

## Save location

Resolve in this order:

1. A path the user names — use it verbatim.
2. No path given — save to the Plasma default, `~/Pictures/Screenshots/`. Create
   the directory if missing.
3. Capturing for your own inspection — save to the temp directory and say so.

Always report the saved path in your reply.

## Commands

`-b` runs in background and exits, `-n` suppresses the notification popup, `-o`
writes to a file. Always pass all three or Spectacle will hang waiting for a
GUI confirmation.

```bash
# Full screen (virtual desktop, all monitors in one image)
spectacle -b -n -f -o "$OUT"

# Active window
spectacle -b -n -a -o "$OUT"

# Window under the cursor, including parent of any popup menu
spectacle -b -n -u -o "$OUT"

# Interactive region — waits for the user to drag a selection.
# Only use this when the user is present and able to drag.
spectacle -b -n -r -o "$OUT"

# Delayed capture, for transient UI that needs a moment to settle
spectacle -b -n -f -d 2000 -o "$OUT"
```

## Scripted region capture

`-r` takes no coordinates — it is drag-select only, so there is no way to
script an exact rectangle. When you need specific coordinates, capture the full
screen and crop afterwards:

```bash
OUT="${TMPDIR:-/tmp}/shot-full.png"
spectacle -b -n -f -o "$OUT"
convert "$OUT" -crop "${W}x${H}+${X}+${Y}" +repage "$OUT"
```

`convert` is ImageMagick 7's `magick`. It operates on the PNG on disk, so
Wayland's lack of an X11 capture path is irrelevant here.

## Verifying a capture

Check the file is a real image before reporting success — a blank or 1x1 frame
means the capture failed silently:

```bash
identify -format "%wx%h %[mean]\n" "$OUT"
```

A working full-screen capture reports the display dimensions and a non-zero
mean. A mean of exactly `0` is an all-black frame: treat that as a failure and
report it rather than showing the user an empty image.

## Gotchas

- **Wayland needs the session environment.** If `WAYLAND_DISPLAY` is unset in
  the shell, Spectacle cannot connect and exits with an error. Sessions
  launched from a TTY or a cron context lack it.
- **No `-w`/`--onclick`.** That flag waits for a click; prefer `-r` for
  interactive selection.
- **`spectacle` is per-display.** On multi-monitor, `-f` captures the whole
  virtual desktop. Crop to isolate one display.
- **Do not print image contents into the conversation.** Read the saved file
  with the image viewer tool when you need to inspect it. Screenshots routinely
  contain credentials, tokens, and terminal output that must not be echoed.

## Workflow

1. Resolve the output path using the save-location rules.
2. Run the matching `spectacle` command.
3. Verify with `identify`.
4. Read the file with the image viewer to confirm what was captured.
5. Report the path, and describe what you saw only if the user asked you to
   look at something.