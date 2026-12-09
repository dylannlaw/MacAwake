# MacAwake docs

Design notes and change history. Read these before you change the project (see [`../AGENTS.md`](../AGENTS.md)).

## Plans

- [Lid helper battery floor](plans/lid-helper-battery-floor.md): the approved plan for the lid helper checking the battery itself.
- [Battery safeguards](plans/battery-safeguards.md): the implementation plan behind the battery-safeguards change.
- [Closed-lid keep-awake](plans/closed-lid.md): the approved implementation plan for the change below.
- [Process trigger](plans/process-trigger.md): the approved plan for watched apps and commands.

## Research

- [2026-12-09 · Security audit](research/2026-12-09-security-audit.md): a full source review; no confirmed vulnerabilities, two leads about the lid helper being fixed, and the rejected claims with reasons.

## Change notes (newest first)

- [2026-12-09 · The lid helper enforces the battery floor itself](changes/2026-12-09-lid-helper-battery-floor.md): `lid-helper.sh` reads `pmset -g batt` and refuses or releases the lid hold at 20% or less on battery, whoever wrote the lease; helper version 2.
- [2026-12-06 · Let the Standard check be started by hand](changes/2026-12-06-workflow-dispatch.md): `standard.yml` has `workflow_dispatch:`, so a failed run can be restarted by hand.
- [2026-12-06 · Follow the shared engineering standard](changes/2026-12-06-engineering-standard.md): `AGENTS.md` keeps only this repository's rules; the shared process is in `docs/STANDARD.md`, and CI runs the shared standard check.
- [2026-12-03 · A shorter README](changes/2026-12-03-shorter-readme.md): Get started now mentions the notification permission; repeated detail is cut from the README in favour of links to the feature pages.
- [2026-12-03 · The latest change wins](changes/2026-12-03-latest-change-wins.md): `macawake hold` now shows as a timer that replaces the mode and ends in Calendar (if it was on) or Off; any later mode change from the panel or a command drops holds.
- [2026-12-03 · View tests](changes/2026-12-03-view-tests.md): the panel's SwiftUI views are drawn in tests, raising whole-project coverage (the Codecov badge) towards 90%.
- [2026-12-03 · Notifications](changes/2026-12-03-notifications.md): banners before a calendar event keeps the Mac awake (with its details), 5 minutes before a timer ends (with add-time buttons) and when it finishes, near the battery limit, when MacAwake or lid-closed mode pauses, and (opt-in) when a watched app finishes; **Settings › Notifications**.
- [2026-12-02 · An agent skill: AI agents keep the Mac awake themselves](changes/2026-12-02-agent-skill.md): a `SKILL.md` for Claude Code, Codex and other agents, installed with `npx skills add`; `macawake hold [minutes]` / `release` (per-process holds with a time limit).
- [2026-12-02 · Cancel old pull request builds](changes/2026-12-02-cancel-old-pr-builds.md): a new commit on a pull request cancels that PR's older Build & Release run; pushes to `main` never cancel, so releases always finish.
- [2026-11-24 · Codecov coverage badge](changes/2026-11-24-coverage-badge.md): `main` coverage is uploaded to Codecov from the Tests workflow and shown as a README badge.
- [2026-11-24 · Unit tests and code-only releases](changes/2026-11-24-unit-tests.md): an XCTest suite with a 95% coverage gate, test hooks so tests never touch the real Mac, and releases only when shipped code changes.
- [2026-11-24 · In-app updates](changes/2026-11-24-in-app-updates.md): the panel shows when a new version is out and installs it with one click (checksum and signature checked, no Open Anyway step); **Check for updates** setting and **⋯ › Check for Updates…**.
- [2026-11-24 · Battery settings by kind of Mac](changes/2026-11-24-device-kind.md): detects MacBook vs Mac mini / Mac Studio / iMac / Mac Pro; MacBooks always get the battery and lid settings, desktops only get UPS-worded battery settings while a UPS is attached.
- [2026-11-24 · Feature pages for watched apps, jobs, lid closed and battery](changes/2026-11-24-more-feature-pages.md): the four features missing from the README table get pages, screenshots and cells, with new `--demo apps|run|lid|battery` states.
- [2026-11-24 · Battery safeguards](changes/2026-11-24-battery-safeguards.md): on battery, pauses keeping awake below a charge limit (default 10%), and optionally when unplugged or in Low Power Mode.
- [2026-11-24 · Feature pages linked from the README](changes/2026-11-24-feature-pages.md): a plain-language page with screenshots for each feature in `docs/features/`, a feature table in the README, and `scripts/screenshots.sh` to retake every screenshot.
- [2026-11-24 · Closed-lid keep-awake](changes/2026-11-24-closed-lid.md): optional keep-awake with the lid closed, even on battery, through a lease-based root helper with battery and heat cut-offs.
- [2026-11-24 · Installer works with macOS's bash 3.2](changes/2026-11-24-installer-bash-3-2.md): fixes "dest?: unbound variable" in `curl … | bash` on stock Macs, and a workflow check to stop it coming back.
- [2026-11-24 · Automation: URLs, `macawake` command, `macawake run`](changes/2026-11-24-automation.md): `macawake://` commands for scripts and Shortcuts, a bundled CLI, and keep-awake holds while a command runs.
- [2026-11-24 · Stay awake while apps are working](changes/2026-11-24-process-trigger.md): Calendar mode can also keep the Mac awake while watched apps or command-line tools (for example AI agents) are busy, with a grace period.
- [2026-11-24 · README screenshots and a demo preview](changes/2026-11-24-readme-screenshots.md): panel screenshots in the README, made with `--preview-panel --demo` sample data; UI changes must update them.
- [2026-11-24 · README stat badges](changes/2026-11-24-readme-badges.md): downloads, release, stars, macOS and license badges in the README header.
- [2026-11-24 · Public repo: security review and contribution workflow](changes/2026-11-24-public-repo-security.md): pre-publication security check, hardened release workflow, contribution and security policies, and a script that protects `main`.
- [2026-11-24 · Install with curl instead of a zip download](changes/2026-11-24-curl-install.md): a one-line Terminal installer that skips the Open Anyway step for the ad-hoc signed app.
- [2026-11-24 · Check-in wakes for events added while asleep](changes/2026-11-24-sleep-check-in-wakes.md): while asleep, wakes briefly in the background every 15 min (configurable) to sync the calendar and schedule wakes for new events.
- [2026-11-24 · Timer ends in Off](changes/2026-11-24-timer-ends-off.md): when a timer runs out or is stopped, the mode becomes Off instead of the previous mode.
- [2026-11-24 · Split README for users, TECHNICAL.md for details](changes/2026-11-24-docs-split.md): a plain-language README, with technical content moved to its own guide.
- [2026-11-24 · Production readiness: icon, release pipeline, fixes](changes/2026-11-24-production-release.md): icon, universal and signed builds, GitHub Releases on `main`, and review fixes.
- [2026-11-24 · Menu bar panel UI](changes/2026-11-24-panel-ui.md): replaces the plain menu with an interactive panel.
- [2026-11-24 · Timer mode](changes/2026-11-24-timer-mode.md): keeps the Mac awake for a chosen time, then returns to the previous mode.
- [2026-11-24 · Wake from sleep for calendar events](changes/2026-11-24-wake-from-sleep.md): schedules a hardware wake for the next event through a root launchd helper.
- [2026-11-24 · Baseline: calendar-driven keep-awake](changes/2026-11-24-baseline.md): the original app, written down after the fact.
