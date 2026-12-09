# The lid helper enforces the battery floor itself

## Summary

`Helper/lid-helper.sh` now reads the battery with `pmset -g batt`. On battery at 20% or less, or when the charge can't be read, it refuses the lid hold and releases one it owns, whoever wrote the lease. The helper version is now 2, so installed copies are offered **⋯ › Update Helpers…**.

## Why

Lead A of the [2026-12-09 security audit](../research/2026-12-09-security-audit.md). The root lid helper trusted any valid lease in the user-writable lease file. The 20% battery floor ran only in the app, so any process running as the user could keep a closed MacBook awake on a low battery: without a prompt, with the lid setting off, and skipping the floor. Plan: [lid-helper-battery-floor](../plans/lid-helper-battery-floor.md).

## Design

The helper checks the battery after the lease check and before deciding. It runs only when a lease asks for the hold.

- **Reading the charge:** it looks for `'Battery Power'` in `pmset -g batt` and keeps the first `NN%`, digits only.
- **Refusing:** at or below 20%, or with an unreadable charge on battery, the lease counts as invalid. The existing rules then apply: never turn the hold on, release only a hold MacAwake owns, and never touch a `SleepDisabled` set by something else.
- **Not picked:**
  - Authenticating the lease writer: a same-user process can read any secret the app holds.
  - Copying the 20%/25% hysteresis: the app already latches, and the helper is stateless.
  - Checking heat in the helper: there's no stable root-readable thermal reading. `pmset -g therm` output is undocumented.

## Files

- `Helper/lid-helper.sh`: battery floor (step 1b), the reason in the off log line, helper version 2, header comment.
- `Tests/MacAwakeTests/LidHelperScriptTests.swift`: new. It runs the real script against a fake `pmset` with scratch lease and state files.
- `TECHNICAL.md`: the lid helper section and its security paragraph.
- `docs/features/lid-closed.md`: one line saying the helper checks the 20% limit too.
- `docs/plans/lid-helper-battery-floor.md`, `docs/research/2026-12-09-security-audit.md`, `docs/README.md`.

## Docs updated

`TECHNICAL.md` and the lid-closed feature page. The README is unchanged, because the behaviour users see (a pause at 20%) is the same. No screenshots changed, because there is no UI change.

## Verified / not verified

- ✅ `./build.sh` passes.
- ✅ `./scripts/coverage.sh` passes, with app-logic coverage at 95% or more.
- ✅ The new tests run the real `lid-helper.sh` through `MACAWAKE_PMSET` with a fake `pmset`, covering:
  - On AC, the hold turns on.
  - At 21%, it turns on.
  - At 20%, it's refused.
  - With an unreadable charge, it's refused.
  - A hold it owns is released when the battery drops, even with a valid lease, and the log gives the battery reason.
  - A `SleepDisabled` set by something else is left alone.
  - Without a lease, no battery read happens.
- ❌ Real `pmset -g batt` output on a MacBook on battery. This Mac is a desktop. The format comes from macOS's standard output (`Now drawing from 'Battery Power'` and ` -InternalBattery-0 (id=…)	NN%; …`).
- ❌ A real lid-closed run, and the **Update Helpers…** upgrade from version 1 to 2 on an installed helper.

## Follow-ups

- Have the helper check heat too, if a stable root-readable thermal source turns up.
- Lead B of the audit (holds across fast user switching) is a separate change.
