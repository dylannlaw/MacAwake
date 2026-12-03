# View tests

## Summary

Tests now draw the menu bar panel, so the SwiftUI views count as covered in the whole-project (Codecov) figure. No app code changed.

## Why

Request: raise unit test coverage from 71% (the Codecov badge) to 90%. Almost all of the gap was `MacAwakeApp.swift`, which no test ran.

## Design

- `ViewSupport.swift` hosts a view in a window that is never shown, lays it out and draws it into a bitmap. `@AppStorage` is pointed at a scratch suite, so the real settings aren't read or written.
- `PanelViewTests.swift` draws the panel in all eight `--demo` states, with Settings closed and open.
- Tests never use `AwakeController.shared`, `MacAwakeApp` or `PreviewWindow`, which would touch the real calendar and wake schedule.
- `PanelStateViewTests.swift` draws the states the demos never show (no calendar access, updates, helper errors, battery pauses on a MacBook and a desktop, kinds of event, an empty watch list). Where a state should add something, it checks the panel gets taller. `makeRig` gained a `device` argument for this.
- These are smoke tests: they check the views draw and have a sensible size, not what they look like.
- [Unit tests and code-only releases](2026-11-24-unit-tests.md) chose not to count views in the coverage gate. The new reason to test them is the 90% target for the whole project. The 95% gate itself is unchanged and still leaves views out.

**Not picked:** excluding `MacAwakeApp.swift` from Codecov (raises the number without testing anything); comparing pixels against stored screenshots (breaks with every macOS or Xcode update); a UI testing library (the app has no dependencies).

## Files

`Tests/MacAwakeTests/ViewSupport.swift`, `Tests/MacAwakeTests/PanelViewTests.swift`, `Tests/MacAwakeTests/PanelStateViewTests.swift`, `Tests/MacAwakeTests/TestSupport.swift`, `TECHNICAL.md`, `docs/README.md`.

## Verified / not verified

- `./scripts/coverage.sh` and `./build.sh` pass.
- Whole-project lines, measured locally the way CI exports them: 69.5% before, 89.6% with the demo states, 93.1% with the other states. Codecov reads slightly higher (71% before) and only updates after a merge into `main`.

## Follow-ups

- Button actions aren't exercised: drawing a view doesn't press anything.
