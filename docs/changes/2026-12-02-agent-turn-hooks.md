# Agent hooks: Claude Code reports when it's working

## Summary

A watched command now also counts as working while its agent has reported a turn under way, whatever its CPU use. Claude Code reports turns through hooks that call a new `macawake agent busy|idle` command. CPU sampling stays as it was for agents without hooks.

## Why

The request was to stay awake only while a Claude or Codex session is still going, and to let the Mac sleep once it ends. The existing *While working* rule judges by CPU (at least 1 % of a core across the process tree). [Stay awake while apps are working](2026-11-24-process-trigger.md) listed the weak spot as a follow-up: an agent waiting on a long model reply can stay under the threshold for longer than the grace period, and the Mac could sleep mid-task. A higher grace period only trades that for staying awake longer after real idle.

## Design

- **The agent says when it's busy.** Claude Code hooks run `macawake agent busy` on `UserPromptSubmit` and `PostToolUse`, and `macawake agent idle` on `Stop`. The command walks up past shells to the process that ran the hook and sends `macawake://busy?pid=…` / `idle?pid=…`.
- **It reuses `ProcessHolds`.** A second instance, `agentTurns`, has a 30-minute `lifetime`. Adding an existing PID now restarts its lifetime. That doesn't change `macawake run` holds in practice. A reported turn ends at `idle`, when the process exits (PID and start time are checked, and a `DispatchSource` watches for the exit), or 30 minutes after the last `busy`. The timeout covers turns with no `Stop`, such as one interrupted with Esc.
- **It's part of watched apps, not a hold.** In `refresh()`, `watchedWorking` adds the watched commands whose names (`ProcessWatcher.names(of:)`, the same matching as the scan) match a reported PID. So it only works in Calendar mode with the setting on and the agent in the list, and Off still means off. The grace period and status text are unchanged.
- **Safe for the agent:** no output (`UserPromptSubmit` output goes into the prompt), always exit 0, and exit 1 on misuse (exit 2 would block the agent's turn). The call runs in the foreground, so a fast `busy` then `idle` can't arrive out of order.

**Options considered and not picked**
- *Reuse `hold`/`release` from the hooks:* holds work in every mode. A hook set up once would keep the Mac awake in Off.
- *Network activity as a signal:* there's no public per-process byte counter. `nettop` would mean running a tool every 30 s and parsing its output. An open socket alone means nothing, because MCP and keep-alive connections stay open while an agent is idle.
- *Disk writes or a running child process as signals:* both are noisy. Idle sessions keep long-lived MCP server children, and nobody has measured how often idle agents write files. They could keep the Mac awake for good, which is the problem *While working* exists to avoid.
- *Editing `~/.claude/settings.json` from the app:* changing another app's config from a menu bar app is intrusive, and merging JSON safely isn't small. The snippet is documented instead.
- *Ending the grace period at `idle`:* left out to keep one rule. The grace period still covers an agent starting the next turn a moment later.

## Files

- `Sources/MacAwake/URLCommand.swift`: `busy` and `idle` commands, with the same PID validation as `hold`.
- `Sources/MacAwake/ProcessHolds.swift`: a `lifetime` per instance, re-adding a PID restarts its lifetime, and a `pids` accessor.
- `Sources/MacAwake/ProcessWatcher.swift`: `names(of:)`, split out of the scan.
- `Sources/MacAwake/AwakeController.swift`: `agentTurns`, `watchedWorking(now:)`, and handling for the new commands.
- `Helper/macawake-cli.sh`: `macawake agent busy|idle`.
- `Tests/MacAwakeTests/`: URL parsing, lifetime restart, `names(of:)`, the controller with an idle process reported busy (including Off and a refused root PID), and the turn ending when the process exits.
- `TECHNICAL.md` (Agent hooks section, command table, layout), `docs/features/watched-apps.md`, `README.md`.

## Verified / not verified

- ✅ `macawake agent busy|idle` under a fake `open` that logs its arguments (on Linux): run by `sh -c` from a process named `fakeagent`, it sent `macawake://busy?pid=<fakeagent's PID>` and then `idle`, printed nothing and exited 0. A bad argument exited 1 with a message on stderr. `bash -n` passes.
- ❌ Not built or tested on macOS: this change was written in a Linux container without Swift or Xcode. Before merging, run `./build.sh` and `./scripts/coverage.sh`.
- ❌ Not checked with a real Claude Code session: that the hooks fire as described, the `pmset -g assertions` reason during a long model reply, and how long each hook call takes.
- No UI change, so no screenshots were retaken.

## Follow-ups

- Codex: wire up a turn-start event if Codex gets one (its `notify` only reports turn completion).
- A **Copy hook setup** button in Settings, if pasting JSON proves too fiddly. That's a UI change, so it needs new screenshots.
