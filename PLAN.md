# stf APP — Plan

Status of the project and what's left. Update as things get done.

## Done

- Menu bar app (Swift, no dependencies) that intercepts the mic/dictation key and swallows it so Siri/dictation never fires.
- Context-aware mute based on the frontmost app:
  - Zoom → `Cmd+Shift+A`
  - Teams → `Cmd+Shift+M`
  - Browser tab title:
    - Google Meet → `Cmd+D`
    - Teams web → `Cmd+Shift+M`
    - Zoom web → `Option+A`
  - Background Zoom meeting (window titled "Zoom Meeting") → mute it via `postToPid`
  - Fallback → toggle system mic input volume (0 / 75)
- "Learn mic key…" menu item (default key codes: 176 mic key, 96 plain F5).
- Decision log at `~/Library/Logs/MicMute.log`.
- `install.sh` / `uninstall.sh`: install to `~/Applications` and register a LaunchAgent (`local.micmute`) for login start.
- Meet title matching fixed so "Meeting notes" etc. don't match (Cmd+D bookmarks the page in browsers).
- README in the stf APP voice. Repo: `KidElectric/stfapp-mac-mic-mute`.

## Needs verification

- Meet detection has not been tested against a real call, in any browser. Check Chrome first, then Safari and Firefox (title formats may differ).
- `install.sh` has only been syntax-checked, not run. Confirm the LaunchAgent starts the app at login and that Quit stays quit until next login.
- Rebuilt/reinstalled copies need Accessibility + Input Monitoring re-granted (path and ad-hoc signature change).

## Known limitations

- Backgrounded Teams can't be detected (window titles don't reveal call state), so it falls through to the system mic toggle.
- Browser detection only sees the active tab. A call in a background tab or another window is missed.
- Any tab titled "Microsoft Teams" or containing "Zoom" triggers a mute shortcut, even if it isn't a call.
- Meet shortcuts are ignored while typing in the chat box.
- No mute indicator: the key can't know the app's mute state, and state isn't synced if you click mute in the app.

## Backlog

Roughly in priority order.

1. **Teams in the background.** Capture window titles during a real Teams call and find a reliable call/meeting signature.
2. **Slack huddles.** Mute is `Cmd+Shift+Space`. Needs the huddle window's title to detect.
3. **Webex.** Mute is `Ctrl+M`.
4. **Discord.** No default mute shortcut. Would need a user-configured one.
5. **FaceTime.** No keyboard mute shortcut known. Skip unless needed.
6. **Rename the app internals to match the branding** (bundle name, menu bar title, log file, LaunchAgent label). Changes the app path, so permissions must be re-granted. Update README at the same time.
7. **Configurable rules** (a small config file mapping app/title → shortcut) instead of hardcoding them in `main.swift`.
8. **Mute feedback.** A menu bar icon or brief on-screen cue showing the last action taken, so you know which app got the keypress.
9. **Stable signing identity.** A real or self-signed certificate would keep macOS permissions across rebuilds.
10. **Meet in a background tab.** Detect via other browser windows/tabs if a reliable way exists.
