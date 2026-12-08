# Builds on GitHub and self-update: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** GitHub builds F3 Code for macOS (arm64 and x64), Windows x64 and Linux x64 for every new T3 Code release, and F3 Code finds, downloads and installs those builds by itself.

**Architecture:** The repo side consists of shell scripts plus one workflow (`check`, `build` matrix, `publish`). The app side lives in the patch series, worked on as commits on branch `f3` in `work/t3code` and exported with `format-patch`:
- packaging identity goes into 0004;
- the cross-platform switch offer goes into 0006;
- the self-update goes into a new patch 0007, which replaces the T3-only check of 0005 in `DesktopUpdates`.

**Tech Stack:**
- bash and GitHub Actions;
- Electron with electron-builder (via T3's `scripts/build-desktop-artifact.ts`);
- Effect (desktop main);
- React (web pill);
- vite-plus tests (`vp test run`).

**Spec:** `docs/superpowers/specs/2026-12-08-builds-and-self-update-design.md`

## Global Constraints

- Repository `frankhommers/f3code`, tap `frankhommers/homebrew-tap`, cask `f3-code`.
- Release tag `f3-<T3 version>-<run number>`. Release assets:
  - `F3-Code-mac-arm64.zip`
  - `F3-Code-mac-x64.zip`
  - `F3-Code-win-x64-setup.exe`
  - `F3-Code-linux-x86_64.AppImage`
  - `f3-release.json`
- `f3-release.json` = `{ "version", "upstreamTag", "assets": { "<platform>-<arch>": { "name", "sha256" } } }`. Platform keys are `mac-arm64`, `mac-x64`, `win-x64` and `linux-x64`.
- App version `<T3 version>-preview.<build date YYYYMMDD>.<run number>`. Local builds use run number `0`.
- Workflow `run-name`: `F3 Code for <tag>`.
- Publishing is all or nothing.
- Builds started by hand for a tag that is not the newest T3 release are published with `--prerelease`. The app reads only normal releases.
- Network use: only GET requests to `api.github.com`, plus release downloads from `github.com` and `objects.githubusercontent.com`, with `User-Agent: F3-Code`. No telemetry.
- Code, identifiers and UI copy in English.
- Never touch T3 Code's app bundle or install folder.
- Never add database migrations.
- Pill copy (exact):
  - `F3 Code <v> is ready`
  - `F3 Code update ready` (only the patches changed)
  - `T3 Code <v> is out, F3 Code follows`
  - `T3 Code <v> is out, F3 Code build failed`
  - `Restart to update`

## Review Focus

1. **The newest release has no asset for this platform, or `f3-release.json` is missing or malformed.** No offer and no crash; the check reports the state as "up to date as far as we know". Test in Task 4.
2. **The download is cut off or the sha256 does not match.** The running app is untouched and the pill shows the error with a retry. Test in Task 5.
3. **macOS `/Applications/F3 Code.app` is not writable, or the app runs from a DMG or translocated path.** Offer the download page instead of swapping. Test in Task 5 (the path check).
4. **GitHub rate limit (403/429) or offline.** No error dialog on the background poll. A manual check says "Could not check for updates". Test in Task 4.
5. **T3 Code is open on Windows or Linux when F3 Code starts.** Offer the switch; Cancel quits F3 quietly. Test in Task 6 (holder detection).

---

### Task 1: Version and release manifest scripts

**Files:**
- Modify: `scripts/version.sh`
- Create: `scripts/release-manifest.sh`, `scripts/test-scripts.sh`

**Interfaces:**
- Produces:
  - `scripts/version.sh <tag> [run number]` prints the version; the run number defaults to `0`.
  - `scripts/release-manifest.sh <version> <upstreamTag> <dir>` writes `<dir>/f3-release.json` from the four asset files in `<dir>`. A file that is missing from `<dir>` is left out of `assets`.

- [ ] **Step 1: Write `scripts/test-scripts.sh` with assertions**
  - `version.sh v0.1.15 12` → `0.1.15-preview.<today>.12`
  - `version.sh v0.1.15` → `…​.0`
  - `version.sh v0.1.16-nightly.20261208.5905 3` → `0.1.16-preview.20261208.5905`. Nightlies keep their own number.
  - The manifest from a temp dir with two fake assets has exactly those two keys, each with the right `sha256` (`shasum -a 256`).
- [ ] **Step 2:** Run `scripts/test-scripts.sh`. Expected: it fails.
- [ ] **Step 3:** Implement both scripts. The manifest uses `jq -n`.
- [ ] **Step 4:** Run `scripts/test-scripts.sh`. Expected: `ok`.
- [ ] **Step 5:** Update `scripts/build-mac.sh` to pass no run number (local = 0), then commit.

### Task 2: Packaging identity for Windows and Linux (into patch 0004)

**Files:**
- Modify in `work/t3code`:
  - `scripts/build-desktop-artifact.ts` (linux block at ~2979–3010, nsis block at ~3030, `artifactName` at 2835);
  - `apps/desktop/resources/installer.nsh` (the process names it looks for).

**Interfaces:**
- Produces build outputs with these names:
  - `F3-Code-<version>-<arch>.<ext>`;
  - Linux `executableName: "f3code"` and `StartupWMClass: "tools.franks.f3code"`, with the Linux target `AppImage` only (no deb);
  - an NSIS install folder and uninstaller named after `F3 Code`. The installer's running-app check looks for `F3 Code`, not the T3 names.
- The protocol (`t3code://`) stays.

- [ ] **Step 1:** Add the `executableName`, `StartupWMClass`, `artifactName` and no-deb changes. Extend `DesktopAppIdentity.test.ts`, or the build script's own test if one exists, with assertions on the new values.
- [ ] **Step 2:** Run `vp test run apps/desktop/src/app/DesktopAppIdentity.test.ts`. Expected: pass.
- [ ] **Step 3:** On the Mac, run `node scripts/build-desktop-artifact.ts --platform mac --target zip --arch arm64 …`. Expected: `F3-Code-*.zip` exists.
- [ ] **Step 4:** `git commit --fixup` onto the 0004 commit, autosquash, export the patches, then commit in f3code.

### Task 3: Workflow

**Files:**
- Rewrite: `.github/workflows/build.yml`

**Interfaces:**
- Consumes: Task 1's scripts.
- Produces: releases as in the Global Constraints. The `check` job has the outputs `tag`, `build` (`true`/`false`) and `prerelease`.

- [ ] **Step 1: `check` job (ubuntu-latest)**
  - Runs on `schedule: "17 * * * *"`, on `workflow_dispatch` (inputs `tag` and `force`) and on push of `patches/**`, `scripts/**` or the workflow.
  - `build=true` when one of these holds:
    - no release has `f3-<tag#v>-` as its prefix;
    - the push was a patches/scripts push;
    - `force` was set.
  - `prerelease=true` when `tag` is not the newest T3 release.
- [ ] **Step 2: `build` matrix**
  - `macos-latest`/mac/arm64/zip, `macos-15-intel`/mac/x64/zip, `windows-latest`/win/x64/nsis, `ubuntu-latest`/linux/x64/AppImage.
  - Each runs `apply.sh`, `vp install` and `build-desktop-artifact.ts` with `F3_UPSTREAM_TAG` and `--build-version "$(scripts/version.sh $tag $GITHUB_RUN_NUMBER)"`.
  - Each runs `check-no-telemetry.sh` on its output. It must accept a zip, an exe or an AppImage: extract or `strings` as needed, and extend the script.
  - macOS also runs `codesign --sign -` before zipping.
  - Each renames its artifact to the fixed asset name and uploads it with `actions/upload-artifact`.
  - The tests of the patched files run once, in the mac arm64 job.
- [ ] **Step 3: `publish` job** (`needs: [check, build]`; it runs only when every build succeeds)
  - Downloads all artifacts and runs `release-manifest.sh`.
  - Runs `gh release create f3-<v>-<run> … [--prerelease]`.
  - Then, when this is not a pre-release and `secrets.TAP_TOKEN` is set, updates the cask (Task 8).
- [ ] **Step 4:** Push and run `gh workflow run build.yml -f force=true`. Expected: all four builds succeed and a release with five assets appears.
- [ ] **Step 5:** Fix whatever fails (Windows and Linux builds have never run). Commit each fix.

### Task 4: F3 release check (new patch 0007, pure logic)

**Files (in `work/t3code`):**
- Create: `apps/desktop/src/updates/F3ReleaseCheck.ts`, `apps/desktop/src/updates/F3ReleaseCheck.test.ts`

**Interfaces:**
- Produces:
  - `export type F3UpdateStatus = { kind: "ready"; version: string; patchesOnly: boolean; asset: { url: string; name: string; sha256: string }; releaseUrl: string } | { kind: "follows"; upstreamVersion: string; url: string } | { kind: "failed"; upstreamVersion: string; url: string } | { kind: "none" }`
  - `export function decideF3Update(input: { currentVersion: string; builtFrom: string; platformKey: string; upstreamTags: ReadonlyArray<string>; newestRelease: { tag: string; htmlUrl: string; manifest: unknown; assetUrls: Record<string, string> } | undefined; newestRunForUpstream: { conclusion: string | null; htmlUrl: string } | undefined }): F3UpdateStatus`
  - `export function platformKeyOf(platform: NodeJS.Platform, arch: string): string | undefined`
  - `export const checkF3Once: (input: { currentVersion: string; builtFrom: string; platformKey: string }) => Effect<F3UpdateStatus, CheckError, HttpClient>`. It fetches `pingdotgg/t3code` releases, the latest release of `frankhommers/f3code` with its `f3-release.json` asset, and `actions/workflows/build.yml/runs?per_page=10` filtered on `display_title === "F3 Code for <tag>"`.

- [ ] **Step 1: Tests for `decideF3Update`**
  - A newer manifest version with this platform's asset → `ready`. `patchesOnly` is true when `upstreamTag` equals `builtFrom`.
  - The manifest lacks the platform → `none`.
  - A malformed manifest → `none`.
  - Upstream is newer with no F3 release for it, and the newest run is `in_progress` or absent → `follows`.
  - The same, with the run's conclusion `failure` → `failed`, with the run URL.
  - Everything is current → `none`.
  - A version comparison inside the same T3 version: `0.1.15-preview.20261209.13` > `0.1.15-preview.20261208.12`.
- [ ] **Step 2:** Run `vp test run apps/desktop/src/updates/F3ReleaseCheck.test.ts`. Expected: fail.
- [ ] **Step 3:** Implement. Reuse `newestUpstreamTag` from `UpstreamVersionCheck.ts` and `compareSemverVersions`. Validate the manifest with `effect/Schema`.
- [ ] **Step 4:** Tests pass. Commit as `feat(desktop): F3 Code updates itself from its own releases`.

### Task 5: Download and install (patch 0007)

**Files (in `work/t3code`):**
- Create: `apps/desktop/src/updates/F3SelfInstall.ts` and its test.
- Modify: `apps/desktop/src/updates/DesktopUpdates.ts`, `packages/contracts/src/ipc.ts`, `apps/desktop/src/window/DesktopApplicationMenu.ts`, `apps/web/src/components/desktopUpdate.logic.ts`, `apps/web/src/components/sidebar/SidebarUpdatePill.tsx`.

**Interfaces:**
- Consumes: Task 4's `checkF3Once` and `F3UpdateStatus`.
- Produces:
  - `DesktopUpdateState.f3Update?: F3UpdateStatus` replaces `upstreamRebuild`. `upstreamRebuild` and its uses go away.
  - `F3SelfInstall.download(asset): Effect<string /* local path */>` streams to a temp dir and checks the sha256.
  - `F3SelfInstall.install(path, platform): Effect<void>`:
    - mac: `ditto -x -k` next to the app, `codesign --verify --deep --strict`, `xattr -dr com.apple.quarantine`, then `launchctl submit -l tools.franks.f3code.update` with a script that waits for the pid, swaps the bundle and runs `open`;
    - win: spawn the installer detached with `/S --force-run`;
    - linux: copy over `process.env.APPIMAGE`, `chmod +x`, spawn detached.
    - Then `app.quit()`.
  - `F3SelfInstall.canSelfInstall(execPath, platform, env): boolean`. It is false for a mac bundle outside a writable folder or under `/AppTranslocation/`, and for Linux without `APPIMAGE`.

- [ ] **Step 1: Tests**
  - `canSelfInstall` covers the cases above.
  - `download` with a wrong sha256 fails with `ChecksumMismatch` and removes the temp file. Use a local HTTP server or a stubbed `HttpClient`.
- [ ] **Step 2:** Implement. In `DesktopUpdates`, the 0005 branch now runs `checkF3Once`:
  - `ready` → `status: "available"`, and `download` runs `F3SelfInstall.download` → `status: "downloaded"`;
  - `install` → `F3SelfInstall.install`;
  - `follows`/`failed` → `status: "available"` with the pill click opening `url`;
  - when `canSelfInstall` is false, a `ready` click opens `releaseUrl`.
- [ ] **Step 3: Pill, tooltip and menu dialog** use the exact copy from the Global Constraints. "Update everything" never overrides `f3Update`.
- [ ] **Step 4:** Run `vp test run apps/desktop/src/updates apps/web/src/components` and `vp lint`. Expected: pass, except the already-known failures noted in the README.
- [ ] **Step 5:** Commit (fixup into 0007). Fold away 0005's now-unused pieces (keep `UpstreamVersionCheck.ts` helpers that 0007 uses). Export the patches and update `patches/series`, then commit in f3code.

### Task 6: Switch offer on Windows and Linux (into patch 0006)

**Files (in `work/t3code`):**
- Modify: `apps/desktop/src/app/DesktopSharedDataSwitch.ts` and its test.

**Interfaces:**
- Produces:
  - `findHolder(userDataPath, platform): { pid: number; name: string } | undefined`.
  - mac and linux read the pid from `SingletonLock`. Linux takes the executable from `readlinkSync("/proc/<pid>/exe")` and the name from the AppImage or `.desktop` basename; skip it when the executable is our own.
  - win runs `tasklist /FO CSV /NH` and picks the first `T3 Code*.exe` whose pid is not ours.
  - Closing: mac/linux `SIGTERM`; win `taskkill /PID <pid> /T` without `/F`.
  - `offerSwitch` no longer returns early off-darwin.

- [ ] **Step 1: Tests**
  - `parseTasklistCsv` picks `T3 Code (Beta).exe` with its pid.
  - It ignores `F3 Code.exe`.
  - `linuxHolderName("/tmp/.mount_T3-Code-xyz/t3code")` → `T3 Code`.
- [ ] **Step 2:** Implement, run the tests, then fixup into 0006 and export.

### Task 7: Local end-to-end check on this Mac

- [ ] **Step 1:** Build and install locally (version `…​.0`, which is lower than every CI build). Use the launchd swap from memory.
- [ ] **Step 2:** In the installed F3, the pill shows `F3 Code <v> is ready`. Click it, then `Restart to update`. F3 restarts as the CI version (check `CFBundleShortVersionString`), and chats and settings are intact.

### Task 8: Homebrew tap

**Files:**
- New repo `frankhommers/homebrew-tap`: `Casks/f3-code.rb`, `README.md`.
- Create in f3code: `scripts/update-cask.sh <version> <tag> <sha arm64> <sha x64>`, which rewrites the cask from a template.

- [ ] **Step 1:** Write the cask:
  - `version`, `sha256 arm:/intel:`, `url "https://github.com/frankhommers/f3code/releases/download/#{tag}/F3-Code-mac-#{arch}.zip"`;
  - `app "F3 Code.app"`, `auto_updates true`;
  - `postflight` runs `xattr -dr com.apple.quarantine "#{appdir}/F3 Code.app"`;
  - `zap` empty (the data is T3's).
- [ ] **Step 2:** Run `brew style` and `brew audit --cask --tap frankhommers/tap f3-code`, plus a test install in a temp appdir (`brew install --cask --appdir=/tmp/brew-apps`). Expected: the app is there and not quarantined.
- [ ] **Step 3:** Ask Frank for a fine-grained token (contents write on the tap) via `request_secret`, and store it with `gh secret set TAP_TOKEN`. The publish step clones the tap with it, runs `update-cask.sh` and pushes.
- [ ] **Step 4:** Update the README of f3code with install instructions (brew, or the release downloads), the update behaviour and the workflow. Commit.
