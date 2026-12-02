# Agent turns from session transcripts

## Summary

A watched `claude` or `codex` with the *While working* rule now also counts as working while its own session transcript shows a turn under way: a prompt or tool result waiting on the model, or a tool call that hasn't returned. This holds even with no CPU use. There's nothing to set up; the CPU rule still applies as before.

## Why

The request was to keep the Mac awake only while a Claude or Codex session is still going, and let it sleep once it ends. The *While working* rule judged that by CPU (at least 1 % of a core across the process tree). [Stay awake while apps are working](2026-11-24-process-trigger.md) listed the weak spot as a follow-up: an agent waiting on a long model reply, or on a quiet tool, can stay under the threshold longer than the grace period, and the Mac could sleep mid-task.

## Design

- **Read what the agents already write.** Claude Code keeps `~/.claude/projects/<project>/<session>.jsonl` and Codex keeps `~/.codex/sessions/YYYY/MM/DD/rollout-*.jsonl`. Both append an entry per message, tool call and tool result. The last entry shows who has the turn. `AgentSessions` reads the last 512 KB of transcripts written in the last 30 minutes, and walks back over at most 64 entries to the last one it recognises.
  - **Claude Code**, checked against a real transcript: each reply block is its own entry, written when the reply is complete, and every block carries the reply's `stop_reason`. A user prompt or `tool_result` means the model is working; `stop_reason: tool_use` means a tool is running; `end_turn` means done. A replay of a real session went "open" at each prompt and "ended" exactly at each final answer.
  - **Codex**, from its rollout format, not checked against a real file: user prompts, `reasoning`, tool calls and outputs, and `task_started` mean open. Assistant messages, `task_complete` and `turn_aborted` mean ended. Start-up context messages (`<environment_context>`, `<user_instructions>`) are skipped.
- **Hooked into the scan.** In `ProcessWatcher.active`, a watched `claude`/`codex` item with a running process counts if its agent has an open turn. The check runs before the CPU baseline, so it works on the first scan after launch or wake. Transcripts are read at most once per scan, and only when such an item is running. Calendar mode, the setting, the grace period and Off are unchanged.
- **Failing safe.** Unknown formats, half-written last lines and oversized entries mean "no opinion", which falls back to the CPU rule. A transcript quiet for 30 minutes stops counting, so a crashed session or an unanswered permission prompt keeps the Mac awake for at most 30 minutes. A busy long tool is still caught by CPU.
- **Privacy:** read-only, local, and only the structure of the last entries; nothing is stored or sent.

**Options considered and not picked**
- *Claude Code hooks calling a `macawake agent busy|idle` command.* This was implemented first on this branch and then reverted before merging: people would have to edit Claude Code's settings, and MacAwake should work without setup. It also didn't help Codex.
- *Network activity:* there's no public per-process byte counter (`nettop` would mean running a tool every 30 s and parsing its output). Idle agents also keep MCP and keep-alive connections that send small amounts of traffic, so it could keep the Mac awake for good.
- *Disk writes or running child processes as signals:* both are noisy. Idle sessions keep long-lived MCP server children.
- *Transcript modification time alone:* nothing is written during a long model reply, so it has the same gap as CPU. The last entry's content is what closes it.

## Files

- `Sources/MacAwake/AgentSessions.swift` (new): finding recent transcripts, reading their tail, and judging Claude Code and Codex entries.
- `Sources/MacAwake/ProcessWatcher.swift`: `sessions`, and the open-turn check for watched `claude`/`codex` items.
- `Sources/MacAwake/AwakeController.swift`: `TestHooks.agentHome`, so tests never read the real transcripts.
- `Tests/MacAwakeTests/AgentSessionsTests.swift` (new); `ProcessTests.swift`, `AwakeControllerTests.swift`, `TestSupport.swift` (`copyProgram`, `writeTranscript`; the rig uses its own home folder).
- `TECHNICAL.md`, `docs/features/watched-apps.md`, `README.md`.

## Verified / not verified

- ✅ The Claude Code rules, ported to a short script, replayed against a real, live Claude Code transcript: open at each prompt, ended at each final answer, no false flips across 229 entries.
- ❌ Not built or tested on macOS: written in a Linux container without Swift or Xcode. Before merging, run `./build.sh` and `./scripts/coverage.sh`.
- ❌ Codex rules not checked against a real rollout file.
- ❌ Not checked in the installed app with a real long agent run (`pmset -g assertions` during a long model reply), or with the Claude desktop app's sessions.
- No UI change, so no screenshots were retaken.

## Follow-ups

- Check the Codex rules against a real rollout file, especially whether `task_complete` is written.
- Read `CLAUDE_CONFIG_DIR` / `CODEX_HOME` if anyone uses them. A GUI app doesn't see shell variables, so this would need a setting.
- Agents launched with another watched name (`gemini`, `aider`…) still rely on CPU. Add their transcript formats if they keep one.
