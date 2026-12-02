# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-12-02

First public release.

### Added

- `openEuler-recorder`, a bash CLI with `start`, `stop`, `status`, `list` and `play` subcommands, plus `--version` and `--help`.
- Full-screen capture, and region capture in `WIDTHxHEIGHT+X+Y` form with the region validated before `ffmpeg` is started.
- `SCREEN_RECORD_DIR`, `SCREEN_RECORD_FPS` and `SCREEN_RECORD_AUDIO` environment variables, and `DISPLAY` detection with a `:0` fallback.
- Background recording through `nohup`, with a state file holding the PID and the output path in `$XDG_RUNTIME_DIR` (falling back to `/tmp`) and `ffmpeg` output in a log file beside it.
- A one-second liveness check after launch, so a failed `ffmpeg` start prints the tail of the log and exits non-zero instead of reporting a false success.
- Graceful stop that escalates from `SIGINT` to `SIGTERM` and only then to `SIGKILL`, leaving the MP4 index written in the normal case, and reports the finished file with its size.
- H.264 MP4 output using `libx264 -preset ultrafast`, `-pix_fmt yuv420p` and `-movflags +faststart`, with optional PulseAudio audio encoded as AAC at 128 kbps.
- Automatic filenames (`rec-YYYYmmdd-HHMMSS.mp4`), `.mp4`/`.mkv`/`.webm` extensions preserved, and recordings kept in `~/Videos/Recordings`.
- `openEuler-recorder-gui`, a PyQt5 window with start/stop buttons, a live duration that grows to `hh:mm:ss`, a 1–60 fps spin box, region input with validation, and the same optional system audio.
- A tray icon that toggles recording on a single click, a confirmation prompt when the window is closed mid-recording, settings locked while recording, the finished file's size in the status line, and an error dialog carrying the last of `ffmpeg`'s output if it dies on its own.
- Playback of the latest recording with `ffplay` and opening the recordings folder with `xdg-open`.
- `install.sh` with per-user (`~/.local`), `--system` (`/usr/local`) and `--prefix` installs, an `--uninstall` mode, dependency warnings for `ffmpeg` and PyQt5, and a rewritten `Exec` line so the menu entry works when `~/.local/bin` is not on `PATH`.
- An RPM spec (`packaging/openEuler-recorder.spec`, `BuildArch: noarch`, requiring `ffmpeg` and `python3-qt5`), a `packaging/build-rpm.sh` helper and an AppImage recipe under `packaging/appimage`.
- A desktop entry, a scalable icon, and documentation covering publishing through EUR and onboarding into the openEuler repositories.

[0.1.0]: https://github.com/BOU-A/openEuler-recorder/releases/tag/v0.1.0
