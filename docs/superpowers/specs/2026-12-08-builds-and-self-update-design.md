# F3 Code: builds on GitHub and self-update

## Why

A new T3 Code release now means: apply the patches locally, build, install. Frank wants GitHub
to do the building (for Mac, Windows and Linux), F3 Code to update itself from those builds, a
Homebrew tap for the first install, and an update pill that says plainly where things stand:
"T3 Code 0.1.15 is out, and F3 Code 0.1.15 is ready".

## Goals

- GitHub Actions builds F3 Code for every new T3 Code release without anyone starting it, and
  can also be started by hand (with an optional T3 Code tag).
- Builds for macOS arm64 and x64, Windows x64 and Linux x64.
- F3 Code finds its own new builds, and installs one and restarts when you click.
- The update pill tells T3 Code's state and F3 Code's state together (see "Pill").
- `brew install --cask frankhommers/tap/f3-code` installs it on a Mac.

## Non-goals

- Apple Developer ID, notarization, Windows code signing. Without them macOS cannot use the
  standard Electron updater (Squirrel.Mac checks the signature), so the Mac gets its own swap.
  Windows shows a SmartScreen warning on first install.
- Windows arm64 and Linux arm64 (can be added to the matrix later).
- Nightly builds of F3 Code. F3 Code follows T3 Code releases only.

## Anti-goals

- No telemetry. The updater does GET requests to the GitHub API and release downloads, and
  nothing else.
- F3 Code never installs plain T3 Code and never touches T3 Code's app or data (`~/.t3`,
  `t3code-v2`).
- An update never leaves you without a working app: a failed download or a broken zip keeps the
  running app as it is.

## Constraints

- Repository: `frankhommers/f3code` (public, so macOS runners are free). Tap:
  `frankhommers/homebrew-tap`.
- Everything stays in the patch series; a new patch `0007-…f3-code-updates-itself…` holds the
  app side. Patch 0005 (upstream check) is folded into it or extended, and patch 0006 grows its Windows and
  Linux side; the builder decides how.
- The app is ad-hoc signed on macOS, as now.

## Approaches considered

- **A. Homebrew does the update**: the pill runs `brew upgrade`. Simple, but only for brew
  installs and only on the Mac.
- **B. F3 Code updates itself from its own GitHub releases** (picked by Frank): works with or
  without brew, on every platform.
- **C. Buy a Developer ID**: the standard updater works everywhere, but costs 99 dollars a year.

## Design

### Releases

Each build publishes a GitHub release `f3-<T3 version>-<run number>` (for example
`f3-0.1.15-12`) with:

- `F3-Code-mac-arm64.zip`, `F3-Code-mac-x64.zip`, `F3-Code-win-x64-setup.exe`,
  `F3-Code-linux-x86_64.AppImage`;
- `f3-release.json`: `{ version, upstreamTag, assets: { "<platform>-<arch>": { name, sha256 } } }`.

The app version stays a preview version (so T3's own feed never applies), but its last number
becomes the workflow run number: `0.1.15-preview.20261208.12`. Newer build means higher version.

### Workflow

- `check` job (ubuntu, every hour and by hand): finds the newest T3 Code release; when there is
  no F3 release for it yet, or the patches changed since the last release, or the run was
  started by hand, it starts the build jobs. Otherwise it stops after a few seconds.
- `apply` job: applies the patches and runs the tests of the patched files.
- `build` matrix: mac arm64 (`macos-latest`), mac x64 (`macos-15-intel`), windows x64
  (`windows-latest`, nsis), linux x64 (`ubuntu-latest`, AppImage). Each runs the telemetry check
  on its own output.
- `publish` job: writes `f3-release.json`, creates the release, and updates the cask in the tap (needs a token secret `TAP_TOKEN` with write access to
  `frankhommers/homebrew-tap`; Frank creates it).

### In the app

One check 15 seconds after startup, every 4 hours, and from "Check for Updates…" in the menu.
It reads three things from GitHub: the newest T3 Code release, the newest F3 Code release (with
its `f3-release.json`), and the newest workflow run for the newest T3 tag.

**Pill**, newest first:

| Situation | Pill | Click |
| --- | --- | --- |
| F3 build newer than this one | "F3 Code 0.1.15 is ready" (or "F3 Code update ready" when only the patches changed) | Download, then "Restart to update" |
| T3 newer, F3 build for it not there yet | "T3 Code 0.1.15 is out, F3 Code follows" | Opens the T3 release notes |
| T3 newer, newest run for it failed | "T3 Code 0.1.15 is out, F3 Code build failed" | Opens the run |
| Nothing new | no pill | |

The pill takes precedence over T3's "update everything" mode, as now.

**Install**, after the download is checked against the sha256 in `f3-release.json`:

- macOS: unzip with `ditto` next to the app, check `codesign --verify`, remove the quarantine
  flag, then hand the swap to a launchd job (`launchctl submit`) that waits for F3 Code to exit,
  replaces the `.app`, and opens it again. F3 Code quits itself. When the app folder is not
  writable, the pill offers the download in the browser instead.
- Windows: run the NSIS installer silently after quitting, and start F3 Code again.
- Linux: replace the AppImage at `$APPIMAGE` and start it again. Other Linux installs get the
  download link.

### Homebrew

`frankhommers/homebrew-tap/Casks/f3-code.rb`: arm64 and x64 zips, `auto_updates true` (F3 Code
updates itself, so `brew upgrade` leaves it alone), and a postflight that removes the
quarantine flag so macOS does not call the unsigned app damaged.

### Calls made while writing this (check these)

- **Windows and Linux are like the Mac**: F3 Code installs next to T3 Code (own install folder,
  own uninstaller, own executable name `f3code`, own `.desktop` file and `StartupWMClass`) and
  shares T3 Code's data. The `t3code://` link handler goes to whichever app registered last, as
  on the Mac. Linux ships only the AppImage, no `.deb`.
- **The switch offer works on every platform** (Frank: Mac-only is not acceptable). Patch 0006
  learns to find the other app on Linux (the `SingletonLock` link holds the pid, as on the Mac;
  `/proc/<pid>/exe` gives its executable) and on Windows (the lock holds no pid there, so look
  for a running T3 Code process by executable name and close it gracefully with `taskkill`
  without `/F`).
- **All or nothing**: a release is published only when every platform built. The app never
  sees a release without its own platform.
- **No issues** (Frank does not need them; GitHub already mails the owner about a failed run).
  Each run is named "F3 Code for vX.Y.Z" (`run-name`). The app reads the newest run with that
  name from the public Actions API: failed means "build failed", with a link to the run.
- **Hand-started builds of an older or nightly tag** are published as GitHub pre-releases; the
  app only looks at normal releases.
- **Version date** is the build date, not the T3 release date.

## Left to the builder

- Whether the Mac swap logic lives in a small shell script in the app's resources or inline.
- How much of T3's update state machine to reuse for download progress.
- The exact runner labels, as long as each platform builds natively.
- Tests: version comparison, `f3-release.json` parsing, the pill states, asset picking per
  platform.
