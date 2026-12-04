# 🤫 stf APP

> *Stop Talking, Friend* — an app. Get it? **stf APP.** Say it out loud. Now say it
> out loud *again*, because you were definitely still unmuted.

You know the moment. You're on a call. You're monologuing about your lunch. Somebody in the
participant list has a tiny microphone icon with a red slash through it, and it's *not them*.
It's you. It's always been you.

Your Mac has a perfectly good microphone key on **F5**. It does... dictation. Nobody has ever
once wanted dictation. This app takes that key and gives it a purpose in life:
**shut yourself up, instantly, in whatever call you're in.**

## How it works

You press the mic key. stf APP looks at what's in front of you, figures out which video-call
app is currently ruining your afternoon, and sends it the correct mute shortcut — because
Zoom, Teams, and Meet could not agree on a shortcut if their lives depended on it.

| You're in… | stf APP presses… |
|---|---|
| Zoom | `Cmd+Shift+A` |
| Microsoft Teams | `Cmd+Shift+M` |
| Google Meet (in a browser tab) | `Cmd+D` |
| Teams in a browser | `Cmd+Shift+M` |
| Zoom in a browser | `Option+A` |
| A Zoom call hiding in the background | Finds it and mutes it anyway |
| Nothing, apparently | Mutes your whole Mac's mic. Nuclear option. Very quiet. |

It also eats the keypress, so Siri doesn't wake up and ask what you want. You want nothing, Siri.
You want silence.

## Install

```sh
./install.sh
```

Builds the app, drops it in `~/Applications`, and registers a LaunchAgent so it starts at login.
A little 🎙 shows up in your menu bar. That's it. That's the whole UI. It's a mute button; it
doesn't need a settings panel.

Then:

1. Grant **Accessibility** and **Input Monitoring** in System Settings → Privacy & Security.
   (macOS needs to be convinced you're not up to something. You are only up to muting.)
2. Click 🎙 → **Learn mic key…** and press your key, so it knows which one is the mic key.
3. Go forth and be quiet.

To run it without installing: `./build.sh && open MicMute.app`.
To make it go away: `./uninstall.sh`. We won't take it personally. We'll just be quiet about it.

## Things that may go wrong (a candid list)

- **Rebuilt it and it stopped working?** The signature changed, so macOS forgot you trusted it.
  Remove it from the Accessibility and Input Monitoring lists and add it back. Classic macOS.
- **Backgrounded Teams** can't be detected. Teams doesn't tell anyone whether you're in a call.
  Rude. In that case you get the nuclear option (system mic mute).
- **Browser detection is by tab title.** If you have a non-call tab called "Zoom", we'll cheerfully
  try to mute it. We have no shame.
- **No mute light.** The key can't know whether you're muted. When in doubt, look at the actual
  mic icon in the app. Trust, but verify. Mostly verify.
- **Not synced.** If you mute by clicking in the app, then press F5, you're unmuted again.
  Congratulations, you've invented a toggle.

## Debugging

Every decision is logged to `~/Library/Logs/MicMute.log` (menu → *Open log*). Handy for
answering "why did it do *that*" in the voice of someone who just muted the wrong thing.

## Contributing

PRs welcome. Make the key smarter, add another app, or teach it to detect Slack huddles.
Please keep the jokes at roughly this level. Lower is fine. Higher is probably a mistake.

---

*Built because Apple gave us a volume key, a brightness key, and a mic key that does dictation —
and not one single key that tells the room you're done talking.*
