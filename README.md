# MicMute

A tiny macOS menu bar app that turns the mic/dictation key (F5) into a context-aware mute toggle.

It checks the frontmost app (and browser tab title) and sends the right shortcut:

| Frontmost | Shortcut sent |
|---|---|
| Zoom | Cmd+Shift+A |
| Microsoft Teams | Cmd+Shift+M |
| Browser tab titled "Meet…" | Cmd+D |
| Browser tab with "Microsoft Teams" | Cmd+Shift+M |
| Browser tab with "Zoom" | Option+A |
| Anything else | Mutes a background Zoom meeting if one exists, otherwise toggles system mic input |

The keypress is swallowed, so Siri/dictation never fires.

## Build & run

    ./build.sh
    open MicMute.app

Grant **Accessibility** and **Input Monitoring** in System Settings → Privacy & Security.
Then use the menu bar icon → **Learn mic key…** and press your key (default codes: 176, 96).

Decisions are logged to `~/Library/Logs/MicMute.log`.

## Known limits

- Backgrounded Teams isn't detected (window titles don't reveal call state).
- Browser matching is by tab title, so a non-call tab titled "Microsoft Teams" or "Zoom" will trigger it.
- The apps' mute state isn't synced with the key.
