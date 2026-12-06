# F3 Code

T3 Code with a few patches on top, rebuilt for every new T3 Code release.

F3 Code uses T3 Code's own data (`~/.t3` and the `t3code-v2` app folder), so you can switch
between T3 Code and F3 Code. They share a single-instance lock, so only one of them runs at a time; F3 Code offers to close T3 Code when it is open (patch 0006).

## Patches

One patch per topic, applied in the order of [`patches/series`](patches/series). Remove a line
there to leave a patch out.

| Patch | What it does |
| --- | --- |
| `0001-…guest-links…` | Settings > Labs > Guest link address: guest links on your own host (behind your own HTTPS reverse proxy) instead of T3 Connect. |
| `0002-…wider-model-picker…` | The model list is 560 px wide instead of 360 px, so long model names fit. |
| `0003-…no-product-analytics` | No product analytics: nothing is recorded or sent, and the ingest key and host are gone. The Labs setting "Agent feedback" (reports to the T3 team) is gone too. OTLP export still goes only where you configure it. |
| `0004-…brand-the-app-as-F3-Code` | The app is called F3 Code, with bundle id `tools.franks.f3code`. |
| `0005-…report-when-T3-Code-has-a-newer-version…` | F3 Code has no update feed. 15 seconds after startup and every 4 hours it asks GitHub for the newest T3 Code tag on the channel it was built from; when that is newer, the update pill says F3 Code needs a new build and links to the T3 release notes. |
| `0006-…offer-to-switch-when-T3-Code-is-already-open` | F3 Code and T3 Code share one data folder, so only one can run. When T3 Code is open, F3 Code asks to close it and starts in its place instead of quitting without a word. |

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

The build version is always a preview version (`scripts/version.sh`: `v0.1.13` becomes
`0.1.13-preview.<date>.1`, a nightly keeps its number with `nightly` replaced by `preview`). Preview builds have no update feed, so F3 Code never
updates itself to plain T3 Code.

## Changing a patch

1. `scripts/apply.sh` (the patches are now commits on branch `f3` in `work/t3code`).
2. Change the code in `work/t3code` and amend the commit, or rebase interactively.
3. Export: `git -C work/t3code format-patch --zero-commit --no-signature -o ../../patches "$(cat work/base-tag)"..f3`,
   then update `patches/series`.

## GitHub Actions

`.github/workflows/build.yml` runs daily. When there is a new T3 Code release (or the patches
changed) it applies the patches, runs the tests of the patched files, builds the app, checks it
for telemetry and publishes `F3-Code-arm64.zip` as a release. When a patch no longer applies it
opens an issue instead.
