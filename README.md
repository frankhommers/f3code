# F3 Code

T3 Code with a few patches on top, rebuilt for every new T3 Code release.

F3 Code uses T3 Code's own data (`~/.t3` and the `t3code-v2` app folder), so you can switch
between T3 Code and F3 Code. They share a single-instance lock, so only one of them runs at a time; F3 Code offers to close T3 Code when it is open (patch 0006).

## Install

- macOS: `brew install --cask frankhommers/tap/f3-code`, or download `F3-Code-mac-arm64.zip`
  (Apple silicon) or `F3-Code-mac-x64.zip` (Intel) from the
  [releases](https://github.com/frankhommers/f3code/releases). The app is not notarized: the cask
  removes the quarantine flag; after a manual download run
  `xattr -dr com.apple.quarantine "/Applications/F3 Code.app"`.
- Windows: `F3-Code-win-x64-setup.exe` (not signed, so SmartScreen asks once).
- Linux: `F3-Code-linux-x86_64.AppImage`.

F3 Code installs next to T3 Code and updates itself: the update pill says when a new F3 Code
build is ready, when T3 Code has a release that F3 Code still follows, or when that build failed.

## Patches

One patch per topic, applied in the order of [`patches/series`](patches/series). Remove a line
there to leave a patch out.

| Patch | What it does |
| --- | --- |
| `0001-…guest-links…` | Settings > Labs > Guest link address: guest links on your own host (behind your own HTTPS reverse proxy) instead of T3 Connect. |
| `0002-…wider-model-picker…` | The model list is 560 px wide instead of 360 px, so long model names fit. |
| `0003-…no-product-analytics` | No product analytics: nothing is recorded or sent, and the ingest key and host are gone. The Labs setting "Agent feedback" (reports to the T3 team) is gone too. OTLP export still goes only where you configure it. |
| `0004-…brand-the-app-as-F3-Code` | The app is called F3 Code, with bundle id `tools.franks.f3code`. On Windows and Linux it installs next to T3 Code: its own install folder, executable `f3code`, launcher, window class and Windows AppUserModelID `tools.franks.f3code`; Linux ships only the AppImage. The publisher (Windows) and copyright (macOS About) are F3 Tools (`F3 Tools <f3@franks.tools>` as Linux maintainer) instead of T3 Tools, the homepage is this repository and the description starts with "F3 Code (fork of T3 Code)". |
| `0005-…F3-Code-updates-itself…` | F3 Code has no update feed. 15 seconds after startup, every 4 hours and on Check for Updates it reads the newest T3 Code release, the newest F3 Code release (with its `f3-release.json`) and the recent build runs from GitHub. When a build is ready, the pill shows a download icon ("F3 Code 0.1.15 is ready" / "Click to download and install.", sha256 check, "Restart to update"). While T3 Code is ahead without an F3 Code build yet, it shows a clock icon ("Waiting for F3 Code 0.1.15" or "Building F3 Code 0.1.15") or warning icon ("F3 Code 0.1.15 build failed") with a status popover explaining that nothing is downloadable yet, links to F3 Code builds and T3 Code release notes, and clicking the button re-checks instead of jumping to GitHub. Every build records its F3 Code commit (`-dirty` for a local build with uncommitted patches), and About shows it. A release of the same T3 Code version is offered only when GitHub says its commit follows the build's, so a local build that is level or ahead is never offered an older one; a newer T3 Code version is always offered. The swap is done by a launchd job (macOS), the silent NSIS installer (Windows) or a shell that starts the replaced AppImage (Linux). |
| `0006-…offer-to-switch-when-T3-Code-is-already-open` | F3 Code and T3 Code share one data folder, so only one can run. When T3 Code is open, F3 Code asks to close it and starts in its place instead of quitting without a word (macOS, Windows and Linux). |
| `0007-…filter-the-sidebar-by-environment-with-chips` | With more than one environment, chips under the sidebar header filter the threads by environment (click: only that one, again: all; Shift-click: several; drag: reorder), each with its count of working threads. With one environment chosen, New thread starts on it. Right-click a chip for New thread in…, the project picker limited to that environment. Taken from [T4 Code](https://github.com/imetn/t4code), without its Working shelf. |
| `0008-…notification-hooks…` | Settings > General > Notifications > Notification hooks (desktop): runs local HTTP requests (`GET`/`POST`, optional headers/body/placeholders) or shell commands (JSON on `stdin` + `F3_HOOK_*` env vars) when a thread finishes, fails, hits a usage limit, or needs input/approval/guest review in any connected environment. Stored in `~/.t3/userdata/notification-hooks.json` so T3 Code never strips it, with duplicate, Test button, and last execution status. |

Rule for patches: never add a numbered database migration. T3 Code adds its own, and a
collision makes the database refuse to start in one of the two apps. Store extra state in
settings or in a separate file.

## Branding

`scripts/apply.sh` ends with `scripts/rebrand.sh`, which changes the checkout without committing:

- copies the F3 icons from `branding/overlay` over T3's icons (app icon, favicons, web icons);
- turns the T of the T3 mark into an F (sidebar wordmark and icon sources);
- renames "T3 Code" to "F3 Code" in the text of the web app, the desktop windows, the page title and
  the messages of the server and shared packages. Lines that already say F3 Code, data folder names,
  the `t3` command marker and the name F3 Code gives itself towards other programs (MCP, OAuth, ACP
  and Codex client names, git author) stay as they are, and so do the t3.json schema, policy
  templates and themes.

`branding/make-icons.sh` renders the icons from `branding/mark-paths.env` (needs `rsvg-convert` and
ImageMagick). Set `F3_SKIP_REBRAND=1` to apply only the patches, for example to change one.

## Scripts

- `scripts/apply.sh [tag]` checks out a T3 Code release in `work/t3code` and applies the patches.
  Without a tag it takes the newest release; set `F3_CHANNEL=nightly` for the newest nightly.
- `scripts/build-mac.sh [tag]` applies, installs, builds `F3 Code.app` in `work/out`, checks it
  for telemetry and signs it ad hoc.
- `scripts/check-no-telemetry.sh <app>` fails when the app still contains the analytics endpoint or key.
- `scripts/release-manifest.sh` writes the `f3-release.json` the app reads; `scripts/update-cask.sh`
  writes the Homebrew cask; `scripts/test-scripts.sh` tests the scripts.

The build version is always a preview version, so T3 Code's own update feed never applies
(`scripts/version.sh`: `v0.1.15` becomes `0.1.15-preview.<build date>.<workflow run>`; a local
build gets run number 0). Which build is newer is decided by the F3 Code commit, not by this
number: the workflow writes it into the app and into `f3-release.json`, `scripts/build-mac.sh`
writes it into the app with `-dirty` when `patches/`, `scripts/` or `branding/` have uncommitted
changes. A build from a commit GitHub does not have yet (not pushed) or a dirty one is never
offered a release of the same T3 Code version.

## Changing a patch

1. `scripts/apply.sh` (the patches are now commits on branch `f3` in `work/t3code`).
2. Change the code in `work/t3code` and amend the commit, or rebase interactively.
3. Export: `git -C work/t3code format-patch --zero-commit --no-signature -o ../../patches "$(cat work/base-tag)"..f3`,
   then update `patches/series`.

## GitHub Actions

`.github/workflows/build.yml` checks every hour (and on a push of patches or scripts, or by hand
with an optional T3 Code tag). When a T3 Code release has no F3 Code build yet, it applies the
patches, runs the tests of the patched files, and builds macOS arm64 and x64 (on Apple silicon),
Windows x64 and Linux x64 (on Ubuntu 24.04, as T3 Code does). Each build is checked for
telemetry. Only when every platform built does it publish a release `f3-<T3 version>-<run>`
with the four downloads and `f3-release.json`, and update the cask in
[frankhommers/homebrew-tap](https://github.com/frankhommers/homebrew-tap) (with the `HOMEBREW_TAP_UPDATE_TOKEN`
secret). A build by hand for an older T3 Code tag becomes a pre-release, which the app ignores.
A failed build shows in the app's update pill and GitHub mails the failed run; the hourly check
does not retry it on the same commit (push a fix, or start the workflow by hand).
