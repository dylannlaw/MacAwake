# Plan: the lid helper enforces the battery floor itself

Status: **approved and implemented**: see [the change note](../changes/2026-12-09-lid-helper-battery-floor.md). The implementation matches this plan.

## Goal

A closed MacBook on battery is never held awake by MacAwake's lid helper at 20% charge or less, whoever wrote the lease. This must hold even when the app's own safety checks never ran, for example when another process wrote the lease directly.

This comes from lead A of the [2026-12-09 security audit](../research/2026-12-09-security-audit.md). `Helper/lid-helper.sh` runs as root and sets `pmset -a disablesleep 1` whenever the user-writable lease holds a valid timestamp. The battery floor and thermal pause run only in the app (`AwakeController.updateLid`), so any process running as the user could keep a closed laptop awake on a low battery, without a prompt and with the lid setting off.

## Options considered

| Option | Why / why not |
|---|---|
| **A (picked): the helper reads `pmset -g batt` and refuses the hold at ≤ 20% on battery** | A small change to a reviewed script. It uses a fixed command, keeps only digits, and fails closed when the charge can't be read on battery. It caps the physical-safety damage whoever writes the lease, and needs no new IPC or entitlement. |
| B: authenticate the lease writer (root-owned lease folder, a signed or HMAC'd lease) | A same-user process can read any secret the app holds, and a root-owned folder needs another privileged write path for the app. That's much more root surface for little gain. Rejected. |
| C: move the heat check into the helper too | Root has no stable command-line thermal reading. `pmset -g therm` prints free-form notes whose format isn't documented. Parsing it would add an unreliable check to root code. The heat check stays in the app (a follow-up if a stable source appears). |
| D: copy the app's 20 %/25 % hysteresis into the helper | The helper is stateless per run, and the app already latches at 20% and resumes above 25%. A plain "≤ 20% means no hold" in the helper is enough as a backstop and can't flap the app's own behaviour. |

## Design

- Run the check after the lease check (step 1b), only when the lease asks for the hold, so a lid-off Mac never runs `pmset -g batt`.
- If the output contains `'Battery Power'`, take the first `[0-9]{1,3}%` and keep the digits. If the value isn't a number or is `≤ MIN_BATTERY` (20), set `want=0`. On AC, or with no battery line on AC, nothing changes.
- With `want=0`, the existing table applies. The helper never turns the hold on, and releases one MacAwake owns (logged with the battery reason). A `SleepDisabled` set by something else is still never touched.
- The only new `pmset` call is the fixed `-g batt`. Nothing from the lease or from `pmset` output reaches a command.
- `# macawake-helper-version` goes from 1 to 2, so installed copies are offered **⋯ › Update Helpers…**.

## Files expected to change

- `Helper/lid-helper.sh`
- `Tests/MacAwakeTests/LidHelperScriptTests.swift` (new: runs the script with a fake `pmset`)
- `TECHNICAL.md`, `docs/features/lid-closed.md`
- `docs/changes/2026-12-09-lid-helper-battery-floor.md`, `docs/research/2026-12-09-security-audit.md`, `docs/README.md`

## Verification

- `./build.sh` passes, and so does `./scripts/coverage.sh` (≥ 95%).
- A new XCTest runs the real script through `MACAWAKE_PMSET` against a fake `pmset`, with scratch lease and state files. It covers on AC, battery at 21%, battery at 20%, an unreadable charge, a held hold released when the battery drops, a hold set by something else left alone, and no battery read without a lease.
- It can't be checked here: real `pmset -g batt` output on a MacBook on battery (the format is taken from macOS's documented output), and a real lid-closed run.

## Open questions

None.
