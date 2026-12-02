# Screen Recorder

[简体中文](README.md) | English

A minimal screen recorder for Linux X11: a readable bash script and a small PyQt5 window, both driving `ffmpeg`'s `x11grab`.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Platform: Linux/X11](https://img.shields.io/badge/Platform-Linux%2FX11-blue.svg)

## Why

openEuler 24.03 does have desktop recorders — `deepin-screen-recorder` and `kylin-recorder` are both in EPOL — but each one is welded to the desktop it was written for. One drags in the DDE stack, the other the Kylin stack, and EPOL is not enabled by default. On a minimal install, or on a UKUI desktop, that is either a large pile of dependencies or a dead end.

Screen Recorder takes the other road. It is two scripts that build an `ffmpeg` command line and run it:

- **Nothing to install beyond what you already have.** `ffmpeg`, plus `python3-qt5` if you want the window. Both are in openEuler's `everything` repository.
- **No desktop stack.** It talks to X11 and PulseAudio and nothing else, so it does not care whether you run UKUI, GNOME or a bare window manager.
- **Small enough to read.** The CLI is a single bash script, a few hundred lines with no framework in the way. When a recording comes out wrong you can read the exact `ffmpeg` invocation instead of guessing.

## Features

- Full-screen capture, or a rectangular region given as `WIDTHxHEIGHT+X+Y`, validated before anything starts
- Adjustable frame rate, 1–60 fps in the GUI and `SCREEN_RECORD_FPS` (default 30) in the CLI
- Optional system audio through PulseAudio, in both front ends
- H.264 video in MP4, `yuv420p` with `+faststart`, so the file plays in browsers and on phones
- GUI: start/stop buttons, a live duration, a tray icon that toggles recording on a single click, play the latest clip, open the recordings folder
- CLI: background recording, a state file, and a graceful stop that escalates only as far as it has to
- No third-party Python packages — only the PyQt5 that ships with the distribution

## Requirements

| Requirement | Notes |
|---|---|
| `ffmpeg` | Must be built with `x11grab` and `libx264` |
| `python3-qt5` | GUI only |
| X11 | A running X server. On Wayland, run the app through XWayland |

openEuler / Fedora / RHEL family:

```bash
sudo dnf install ffmpeg python3-qt5
```

Debian / Ubuntu:

```bash
sudo apt install ffmpeg python3-pyqt5
```

On openEuler 24.03 LTS SP4 the project was tested against `ffmpeg-6.1.1-32.oe2403sp4` and `python3-qt5-5.15.6-4.oe2403sp4`, both from the `everything` repository.

## Install

### From source with `install.sh`

```bash
git clone https://github.com/BOU-A/openEuler-recorder openEuler-recorder
cd openEuler-recorder
./install.sh
```

That installs both scripts, the desktop entry, the icon and the documentation under `~/.local`, and checks for `ffmpeg` and PyQt5 as it goes — a missing dependency is a warning, not a failure.

| Flag | Effect |
|---|---|
| *(none)* | install for the current user under `~/.local` |
| `--system` | install under `/usr/local`; needs root |
| `--prefix DIR` | install under `DIR` |
| `--uninstall` | remove an existing installation, keeping your recordings |

The desktop entry is rewritten to point at the absolute path of the installed GUI, so the menu works even when `~/.local/bin` is not on your `PATH`. If you do want the CLI on your `PATH`:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

### From the RPM

```bash
sudo dnf install ./openEuler-recorder-0.1.0-1.*.noarch.rpm
```

The package is called `openEuler-recorder` and installs:

| Path | Contents |
|---|---|
| `/usr/bin/openEuler-recorder` | CLI |
| `/usr/bin/openEuler-recorder-gui` | GUI |
| `/usr/share/applications/openEuler-recorder-gui.desktop` | menu entry |
| `/usr/share/icons/hicolor/scalable/apps/openEuler-recorder.svg` | icon |
| `/usr/share/doc/openEuler-recorder/README.md` | documentation |

### Manually

Copy the files to the same destinations the RPM uses:

```bash
sudo install -Dm755 openEuler-recorder     /usr/bin/openEuler-recorder
sudo install -Dm755 openEuler-recorder-gui /usr/bin/openEuler-recorder-gui
sudo install -Dm644 README.md         /usr/share/doc/openEuler-recorder/README.md
sudo install -Dm644 share/applications/openEuler-recorder-gui.desktop \
    /usr/share/applications/openEuler-recorder-gui.desktop
```

The desktop entry runs `Exec=openEuler-recorder-gui` and looks up `Icon=openEuler-recorder`, so drop the icon in `/usr/share/icons/hicolor/scalable/apps/openEuler-recorder.svg` if you want it in the menu.

## Usage

### GUI

```bash
openEuler-recorder-gui
```

or search for **openEuler Recorder** in the application menu.

| Control | What it does |
|---|---|
| Filename | Leave it empty and you get `rec-YYYYmmdd-HHMMSS.mp4`; `.mp4`, `.mkv` and `.webm` are kept as given |
| Capture | Full screen, or a custom region |
| Region | `WIDTHxHEIGHT+X+Y`, checked before recording starts |
| Frame rate | 1–60 fps, 30 by default |
| Audio | None, or the PulseAudio default source |
| Duration | Live `mm:ss`, switching to `hh:mm:ss` after an hour |
| Tray | A single click toggles recording; the menu can show the window or quit |
| Buttons | Play the latest clip with `ffplay`, or open the folder with `xdg-open` |

Settings are locked while a recording runs, and closing the window mid-recording asks first. When a take ends you get the file name and its size in the status line; if `ffmpeg` dies on its own, the last of its output is shown in a dialog.

### CLI

```bash
# full screen, filename generated for you
openEuler-recorder start

# pick your own filename
openEuler-recorder start demo.mp4

# a 1280x720 region starting at (100,100)
openEuler-recorder start demo.mp4 1280x720+100+100

# stop — always stop this way, so the file is finalized
openEuler-recorder stop

# state, files, playback
openEuler-recorder status
openEuler-recorder list
openEuler-recorder play
```

Recordings land in `~/Videos/Recordings/`.

## CLI reference

`openEuler-recorder <command> [arguments]`

| Command | Description |
|---|---|
| `start [NAME] [AREA]` | Start recording in the background. `NAME` defaults to `rec-<timestamp>.mp4`; `.mp4`, `.mkv` and `.webm` are kept, anything else gets `.mp4` appended. `AREA` is `WIDTHxHEIGHT+X+Y` and is validated first — a malformed region exits `1` before `ffmpeg` is touched. Leave it out to capture the whole screen. After launch the script waits a second and confirms `ffmpeg` is still alive; if it is not, the tail of the log is printed and the command exits `1`. |
| `stop` | Send `SIGINT` and wait up to ten seconds, then `SIGTERM`, then `SIGKILL` with a warning that the file may be incomplete. Prints the output path and its size. Exits `1` if nothing is running. |
| `status` | Print the PID, its elapsed time, and the output file with its current size. |
| `list` | Print the recordings directory and its twenty newest files. |
| `play [NAME]` | Play `NAME`, or the newest recording, with `ffplay -autoexit`. Exits `1` if there is nothing to play or `ffplay` is missing. |
| `--version` | Print the version. |
| `--help` | Print usage. |

What actually runs:

```text
ffmpeg -y -hide_banner -loglevel warning -nostdin \
  -f x11grab [-video_size WxH] -framerate FPS -i $DISPLAY[+X,Y] \
  [-f pulse -i default] \
  -c:v libx264 -preset ultrafast -pix_fmt yuv420p -movflags +faststart \
  [-c:a aac -b:a 128k] OUT.mp4
```

| Environment | Default | Meaning |
|---|---|---|
| `SCREEN_RECORD_DIR` | `~/Videos/Recordings` | output directory |
| `SCREEN_RECORD_FPS` | `30` | frame rate, CLI only |
| `SCREEN_RECORD_AUDIO` | `0` | set to `1` to record PulseAudio system audio, CLI only |
| `DISPLAY` | `:0` | X display to capture |

State and logs live in `$XDG_RUNTIME_DIR`, falling back to `/tmp` when it is unset: a `.state` file holding the PID and the output path, and a `.log` file holding `ffmpeg`'s output.

## Packaging

The project builds into a single RPM called `openEuler-recorder`, version `0.1.0`, MIT licensed, `BuildArch: noarch` — the payload is two scripts, the desktop entry, the icon and the documentation, and nothing is compiled.

```bash
./packaging/build-rpm.sh
sudo dnf install ./openEuler-recorder-0.1.0-1.*.noarch.rpm
```

The spec lives in `packaging/openEuler-recorder.spec` and needs only `Requires: ffmpeg` and `Requires: python3-qt5`; both are runtime requirements, not build ones. An AppImage recipe is in `packaging/appimage/build-appimage.sh`, and `docs/EUR.md` and `docs/openeuler-onboarding.md` cover publishing the package.

## Troubleshooting

**`Cannot open display`, or a black recording.** `x11grab` is talking to the wrong display. Check that `DISPLAY` is set (`echo $DISPLAY`) and that the same user owns the X session. Recording another user's session needs an `xhost` grant. On Wayland, `x11grab` only sees XWayland clients — log into an X11 session for a full-screen capture.

**`Unknown encoder 'libx264'`.** Your `ffmpeg` was built without x264. Install the distribution package rather than a stripped-down local build.

**The GUI does not start: `ModuleNotFoundError: No module named 'PyQt5'`.** Install `python3-qt5` (openEuler, Fedora) or `python3-pyqt5` (Debian, Ubuntu).

**The MP4 will not play, or has zero length.** The recorder was killed instead of stopped. `openEuler-recorder stop` sends `SIGINT`, which is what makes `ffmpeg` write the MP4 index; the command escalates to `SIGTERM` and then `SIGKILL` only if the process refuses to go. Use `stop`, not `kill -9`.

**A recording is still running after I closed the terminal.** That is by design — `start` launches `ffmpeg` under `nohup`. Check with `openEuler-recorder status` and end it with `openEuler-recorder stop`.

**No sound in the recording.** Audio comes from the PulseAudio default source. Check `pactl list short sources`, and in `pavucontrol` set the `Monitor of ...` of the sink you are playing through as the default input. PipeWire systems need the `pipewire-pulse` compatibility layer.

**The menu entry does nothing.** `install.sh` rewrites `Exec` to an absolute path, so a stale entry usually means the script moved. Re-run `./install.sh`, or check the `Exec` line in `~/.local/share/applications/openEuler-recorder-gui.desktop`.

**The tray icon is missing.** It needs a system tray or StatusNotifier host, which some minimal window managers do not provide. The window keeps working without it.

### Known limitations

- X11 only — there is no Wayland or PipeWire capture path.
- No window picking and no cursor toggle; regions are given as coordinates.

## License

MIT — see [LICENSE](LICENSE). Copyright (c) 2026 BOUA.
