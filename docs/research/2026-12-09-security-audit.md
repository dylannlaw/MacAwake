# Security audit, 2026-12-09

A full source review of MacAwake at commit `9c87224`, covering:

- the root helpers
- admin-prompted installs and updates
- the `macawake://` scheme and the command-line tool
- the updater and `install.sh`
- CI
- calendar data
- the whole repository

It was source only: no app code, helper, `sudo` or `pmset` was run. There were two waves of hunting, each candidate was checked by an independent verifier, and the coverage review finished clean.

## Result

There are no confirmed vulnerabilities. Two leads were kept and are being fixed.

| Lead | What | Fix |
|---|---|---|
| A | `lid-helper.sh` (root) turns `SleepDisabled` on for any valid lease in the user-writable lease file. The battery floor and heat pause run only in the app, so any process running as the user could hold a closed laptop awake on a low battery, without a prompt and with the lid setting off. | [The lid helper enforces the battery floor itself](../changes/2026-12-09-lid-helper-battery-floor.md) |
| B | The lid daemon reads only the lease of the account that installed it, and the app releases the lease only on quit. An app left running in a switched-out session keeps `SleepDisabled` on while another account is at the console, and a standard account can't clear it. | The app releases the lid lease when its session is switched out (separate change) |

## Rejected, with the reason

None of these crosses a boundary that a process already running as the user doesn't already control. That process can, for example, show its own admin-password dialog with any text.

- The admin-prompted helper install reads a plist in `$TMPDIR` and the bundle's helper script after the prompt.
- The admin update swap copies from user-writable staging after verification.
- The updater hashes the zip, then unpacks it from the same path.
- `install.sh` verifies the app as the user, then runs `sudo ditto` from staging. The `sudo` branch only finishes for someone who can already `sudo`.
- Any same-user process can choose MacAwake's scheduled wake time (up to 8 days ahead, owner `MacAwake`).
- Signing secrets reach `workflow_dispatch` runs on any branch. Dispatching needs write access, which already allows a workflow that reads the secrets.
- Unanswered calendar invitations keep the Mac awake. This is a product decision, not a boundary crossing.

## Hardening ideas (not findings)

- Stage root installs and update swaps in a root-owned folder and re-verify there.
- Pin the code-signing Team ID once Developer ID signing is used.
- Read the lease and request files with a no-follow open, and give `wake-helper.sh` a length cap.
- Remove `MACAWAKE_PMSET` from the shipped root scripts.
- Clear the lid helper's "owned" state whenever it sees `SleepDisabled` off.
- Put the signing secrets in a GitHub environment that only `main` can deploy to.
- Pin `standard.yml`'s reusable workflow to a SHA.
- Add tests for the attendee-status branches of `isRelevant`.
- Strip control characters from event titles used in the power assertion name.
