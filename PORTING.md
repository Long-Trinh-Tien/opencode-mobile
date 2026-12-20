# iOS 16 port — notes for rebasing

Fork-only branch `ios16` off upstream `anomalyco/opencode-mobile`.
Goal: build the official iOS app for a device stuck on iOS 16.6.1 (TrollStore install,
no Developer Mode, no JIT needed — native SwiftUI app).

## Base

- Upstream base SHA: `956ce60441e34ba6a34273a9a4205c9539e5c922` (upstream `dev`, 2026-12-20)
- Fork `dev` branch: pristine mirror of upstream `dev`. Never commit port work there.
- This clone was shallow (`--depth 1`); run `git fetch --unshallow upstream` before first rebase.

## Port commits (keep tiny, one theme each)

1. `ci(ios16): unsigned IPA build workflow` — the only workflow file; new file, zero conflict surface.
2. `ios16: deployment target 26.0 -> 16.0` — one line in `ios/Project.swift`
   (`let platform = Platform.iOS("26.0")`). Upstream AGENTS.md forbids passing
   `IPHONEOS_DEPLOYMENT_TARGET` to xcodebuild, so the target lives only here.
3. `ios16: Liquid Glass fallback in Glass.swift` — `#available(iOS 26, *)` in the
   `openCodeGlass` helper with a plain material fallback. Direct `glassEffect`
   call sites outside the helper are only touched when the compiler rejects them.
4. Further availability fixes — one commit per API family, guarded at the call site.

## Server version target

- Host PC upgraded to `2.6.3` (latest) once the IPA is ready: the mobile app's
  pairing flow follows the current V2 contract, so pairing is tested against
  2.6.x, not the older 2.4.2 that was installed when the port started.
- Upgrade is done with a controlled service restart after the build is green;
  the Safari polyfill proxy on 49375 is re-checked afterwards.

## Deliberately NOT changed in source

- Extensions (Share / Notifications / Widgets): targets stay in `Project.swift`.
  The packaging step copies only the main app into `Payload/` and drops `PlugIns`.
- Signing settings and upstream entitlements files: the build is unsigned
  (`CODE_SIGNING_ALLOWED=NO`); TrollStore-style ldid signing happens after download,
  outside this repo.
- Dependencies: `Package.resolved` stays upstream-pinned unless a package drops iOS 16
  (TCA 1.26.2 declares iOS 16 support; WebRTC/SwiftMath to be confirmed by builds).

## Rebase procedure (on demand)

1. `git fetch --unshallow upstream && git fetch upstream dev`
2. Diff scan before rebasing: `ios/Project.swift` platform line, `Package.resolved`,
   and new direct `glassEffect` call sites outside `ios/OpenCode/Core/Glass.swift`
   (`grep -rn glassEffect ios/OpenCode --include='*.swift' | grep -v Glass.swift`).
3. `git rebase upstream/dev` — resolve per-theme commits (target first, then glass).
4. Push triggers the `ios16-build.yml` workflow; fix availability errors it reports.
5. Update the base SHA above after a successful rebase.
