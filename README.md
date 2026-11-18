# Spotify for the Omarchy bar

A bar widget for the [Omarchy](https://omarchy.org) shell that shows what Spotify is playing, with playback controls right in the bar. Click it to expand a card with album art, a seek bar and more.

<p align="center"><img src="images/preview.png" alt="Expanded Spotify card" width="320"></p>

## Features

**In the bar**

- Spotify icon, previous / play-pause / next buttons, and the current title and artist
- Long titles scroll while a track is playing
- Click the title or icon to open the expanded card
- Scroll over the widget to skip to the previous or next track
- Middle-click the title to play or pause
- When nothing is playing, the widget shows just the icon and dimmed controls; click it to open Spotify, or switch to it if it's already open

**Expanded card**

- Album art, title, artist and album
- Seek bar with elapsed and total time
- Shuffle, previous, play-pause, next and repeat (off → all → one)
- Volume slider, when your Spotify build exposes volume over MPRIS
- **Open Spotify** button

## Requirements

- Omarchy with the Quickshell-based `omarchy-shell`
- Spotify desktop app (`/usr/bin/spotify`), which publishes its playback over MPRIS
- `hyprctl` and `jq`, both included with Omarchy

## Install

```bash
omarchy plugin add https://github.com/YashmitVaish/oma-spotify-plugin.git --enable
```

It goes in the left section by default; you can pick another section when prompted. To place it right after the workspace switcher:

```bash
omarchy bar move yash.spotify --section left --index 2
```

### Manual install

```bash
git clone https://github.com/YashmitVaish/oma-spotify-plugin.git ~/.config/omarchy/plugins/yash.spotify
omarchy plugin enable yash.spotify
```

If the widget doesn't appear after installing, run `omarchy restart shell`.

## Controls

| Action | Where | Result |
| --- | --- | --- |
| Click | Title or Spotify icon | Open or close the expanded card |
| Click | ⏮ / ⏯ / ⏭ | Previous / play-pause / next |
| Middle-click | Title | Play or pause |
| Scroll | Anywhere on the widget | Previous (up) / next (down) |
| Click | Widget, nothing playing | Open or focus Spotify |

## Troubleshooting

**Spotify won't start ("GPU process isn't usable. Goodbye.")**
This is a Spotify/Chromium issue, not the widget. Add the following flag to `~/.config/spotify-flags.conf`:

```
--no-zygote
```

**The widget doesn't show the current track**
Check that Spotify is visible over MPRIS:

```bash
busctl --user list | grep mpris
```

You should see `org.mpris.MediaPlayer2.spotify`.

**There's no volume slider**
Some Spotify builds don't expose volume over MPRIS, so the slider stays hidden.

## Uninstall

```bash
omarchy plugin remove yash.spotify
```

## License

[MIT](LICENSE)
