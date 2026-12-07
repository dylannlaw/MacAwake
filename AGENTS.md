# Working on MacAwake

This file is the working agreement for anyone changing this repository, human or AI agent. (`CLAUDE.md` just points here.)

MacAwake is a macOS menu bar app (Swift, SwiftUI, no dependencies, built by `build.sh`) that keeps the Mac awake for calendar events, timers and watched apps, with a root wake helper in `Helper/`. See [`README.md`](README.md) for users and [`TECHNICAL.md`](TECHNICAL.md) for how it works.

**Read [`docs/STANDARD.md`](docs/STANDARD.md) first.** It is the shared engineering standard (from [dylannlaw/engineering-standard](https://github.com/dylannlaw/engineering-standard)): read the history, triage, plan, build, verify, document, record, pull request. This file only adds what is specific to this repository, and wins where the two differ. Commands and sensitive paths are in [`standard.json`](standard.json).

## Source of truth

- [`TECHNICAL.md`](TECHNICAL.md): how it works internally, the wake helper and the settings reference.
- The feature pages in [`docs/features/`](docs/features/).

## What needs a plan here

A new feature or mode, anything in `Helper/` or anything else that runs as root, and changes to signing or releases.

## Rules for this repository

- Keep the app small. It's a menu bar app with no dependencies, built by `build.sh`.
- Settings live in `UserDefaults` via `@Published` properties in `AwakeController`. Each `didSet` saves and calls `refresh()`.
- `refresh()` is the one place that decides state. New behaviour hangs off it rather than adding parallel timers.
- Anything that runs as root (`Helper/`) must treat its input as untrusted. Validate strictly and do as little as possible.
- In SwiftUI views, don't use `@State`. With the Command Line Tools toolchain, its macro plugin is missing and the build fails. Use `@StateObject` with a small `ObservableObject` (see `Flag` in `MacAwakeApp.swift`) or `@AppStorage`.
- Never cancel or change power events that MacAwake didn't create. Use owner `MacAwake` and never `pmset schedule cancelall`.

## Verify

```bash
./build.sh
```

The build must finish with no errors. Then check what you changed:

- **UI:** run `build/MacAwake.app/Contents/MacOS/MacAwake --preview-panel --demo calendar --snapshot <scratch>/panel.png` and look at the PNG, then stop the process.
  `--demo` shows made-up events and keeps its settings apart, so it never touches the user's calendar, settings or wake schedule. Use `--demo timer`, `always` or `off` for other modes, and add `-panel.showSettings YES` to open Settings.
  Without `--demo`, the preview runs as a second copy of the app and writes the same wake request as the installed app.
- **Logic:** run `./scripts/coverage.sh` (needs Xcode). Coverage of the app logic must stay at 95% or more. Tests never touch the real calendar, settings, wake schedule or admin prompts: use the hooks in `Tests/MacAwakeTests/TestSupport.swift`.
- **App behaviour:** install the built app, then check `pmset -g assertions | grep -i calendar` during an event.
- **Wake helper:** test `Helper/wake-helper.sh` without root by pointing `MACAWAKE_PMSET` at a fake `pmset` script that logs its arguments. Pass a request file and a state file in a temp folder. Once the helper is installed, check `pmset -g sched | grep MacAwake` and `/var/log/macawake-wake.log`.
- A real sleep/wake cycle usually can't be checked; say so in the change note.

## Docs to keep current

Documentation is split by audience:

- **UI changes:** if the panel looks or behaves differently, retake every screenshot in `docs/screenshots/` with `./scripts/screenshots.sh` (it uses the `--demo` preview), look at them, and update the README, the feature pages in `docs/features/`, and their alt text to match. The README and feature pages must always match what users see.
- **New or changed features:** each feature has a plain-language page in `docs/features/`, linked from the "What it can do" table in the README with a screenshot. A new feature gets a new page, a screenshot and a table cell; a changed feature updates its page.
- **`README.md`**: for people who just use the app, many of them not technical: what it does, why it exists, how to install and use it. Plain language: no code, file paths, commands or internals.
- **`TECHNICAL.md`**: everything else: internals, the wake helper, the settings reference with defaults, building, releases and signing, how to check it's working, troubleshooting commands and the project layout.

If you're unsure where something goes, put the plain-language version in the README and the details in `TECHNICAL.md`, and link from one to the other.
