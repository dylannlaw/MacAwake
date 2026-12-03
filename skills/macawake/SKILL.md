---
name: macawake
description: Keep the user's Mac awake while you work on a long task, then let it sleep again, using the MacAwake menu bar app's `macawake` command. Use when a task will run long enough that the Mac could go to sleep (long builds, test suites, migrations, downloads, multi-step agent work, overnight jobs), when the user says they're stepping away, or when they ask to keep the Mac awake, stop keeping it awake, or check MacAwake's state. macOS only.
---

# MacAwake: keep the Mac awake while you work

MacAwake is a macOS menu bar app that keeps the Mac awake on request. Its `macawake` command lets you
keep the Mac awake for exactly as long as your task needs and let it sleep as soon as you're done.
A Mac that falls asleep mid-task pauses your work until the user comes back.

## Find the command

Use `macawake` if it's on the PATH, otherwise the copy inside the app:

```bash
command -v macawake || ls /Applications/MacAwake.app/Contents/Resources/macawake
```

If neither exists, MacAwake isn't installed: don't try to install it, carry on without it, and mention
it once if the task is long.

## Which command to use

| Situation | Command |
|---|---|
| One long command (a build, test suite, download, script) | `macawake run -- <command> [args…]` |
| A long task made of many steps | `macawake hold [minutes]` at the start, `macawake release` at the end |
| The task is taking longer than you held for | `macawake hold [minutes]` again (it restarts the time limit) |
| The user asks for a fixed time or a mode | `macawake start <minutes>`, `start --until HH:MM`, `always`, `calendar`, `off`, `stop` |
| Check the current mode | `macawake status` |

### `macawake run -- <command>`
Runs the command in the same terminal with the same output and exit code, and keeps the Mac awake
until it exits, without changing MacAwake's mode. Nothing to clean up. Prefer it whenever one command is the
long part. Without MacAwake it falls back to macOS's `caffeinate`.

### `macawake hold [minutes]` and `macawake release`
`hold` switches MacAwake to a timer that lasts while the program that ran it (you, the agent) is open,
for at most `minutes` (default 60, max 1440). It replaces the user's current mode, and shows in their
panel. It ends at whichever comes first: `macawake release`, the time limit, or your session closing.
MacAwake then goes back to Calendar mode if that was on, and otherwise to Off.

- Pick a limit a little longer than you expect the task to take. Run `hold` again to extend it.
- **Before extending, run `macawake status`.** Extend only if it says `timer for a hold`. Anything else,
  including a plain `timer`, means someone has chosen something else since your `hold`. Leave it: another
  `hold` would override their choice.
- **Always run `macawake release` when the task is finished, fails or is abandoned**, before you give
  your final answer. That lets the Mac sleep straight away instead of at the time limit.
- One hold per session: running `hold` again only changes its limit, and one `release` ends it.

## Rules

- Keep the Mac awake only while you're actually working on a task, never "just in case" or after
  you've answered.
- Don't pick a mode (`always`, `calendar`, `off`, `start`, `stop`) unless the user asks. For your own
  work use `run` or `hold`.
- The latest change wins: if the user changes the mode while you work, your hold is dropped.
- `macawake stop` ends a timer and switches MacAwake to Off. Use it only when asked.
- Don't use `sudo`, and don't edit MacAwake's settings with `defaults write`.
- If a command prints "couldn't reach MacAwake", the app isn't running or installed. Carry on with the
  task.

## Example

```bash
macawake hold 90          # starting a refactor plus a full test run
# … edits, builds …
macawake run -- npm test  # covered anyway, but run also works on its own
macawake release          # done: let the Mac sleep normally
```
