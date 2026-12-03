# An agent skill: AI agents keep the Mac awake themselves

> Superseded in part by [The latest change wins](2026-12-03-latest-change-wins.md): it replaces the decision that holds never change the mode: `hold` now shows as a timer and replaces it.

## Summary

MacAwake ships a `SKILL.md` that teaches AI agents (Claude Code, Codex and others that read Agent Skills) to keep the Mac awake for their own long tasks and let it sleep when done. Two new commands back it: `macawake hold [minutes]`, which keeps the Mac awake while the calling program is open with a time limit, and `macawake release`. The skill installs the standard way, with `npx skills add dylannlaw/MacAwake`.

## Why

The request was to stay awake only while a Claude or Codex session is still working, and to let the Mac sleep once the work ends. The *While working* rule judges that by CPU, which misses an agent waiting on a long model reply ([Stay awake while apps are working](2026-11-24-process-trigger.md), follow-ups). Two attempts on this branch were reverted before merging:
1. **Claude Code hooks** calling `macawake agent busy|idle`. Rejected: users would have to edit Claude Code's settings by hand.
2. **Reading the agents' session transcripts** (`~/.claude/projects`, `~/.codex/sessions`) to see whether a turn was open. It worked against a real transcript, but was rejected: MacAwake shouldn't read other apps' files.

The agent knows best when it's working, so it should say so itself, through the command MacAwake already has.

## Design

- **The skill** (`skills/macawake/SKILL.md`) tells the agent:
  - to use `macawake run -- <command>` for one long command
  - to use `hold [minutes]` at the start of a long multi-step task and `release` at the end, including on failure, and `hold` again to extend
  - never to change the user's mode unless asked
  - to skip MacAwake if it isn't installed

  It finds the command on the `PATH` or inside the app.
- **`macawake hold`** builds on `macawake run`'s per-process holds, so it never changes the mode and works in every mode, the same as `run`. The CLI walks up from its parent past shells to the program that ran it (the agent; in Terminal, the terminal app) and sends `hold?pid=P&minutes=N`.
- **Holds now have a per-hold time limit.** `ProcessHolds.add(pid:lifetime:)` sets an expiry (at most the existing 24 h). Adding a held PID again moves the expiry, which is how an agent extends. A hold ends at `release`, at the limit (default 60 min), or when the process exits. So a forgotten `release` costs at most the limit, and a closed session costs nothing.
- **Installing:** `npx skills add dylannlaw/MacAwake -g -a claude-code -a codex`, run once by the user. MacAwake itself never writes into another app's folder. The [`skills`](https://github.com/vercel-labs/skills) CLI is the usual way to install agent skills. It discovers `skills/<name>/SKILL.md` in a GitHub repo, so the repo layout is all it needs, with no package to publish. It knows each agent's folder (`~/.claude/skills/` for Claude Code; `~/.agents/skills/` for Codex, Cline, Zed and others) and has `update`.

**Options considered and not picked**
- *Hooks* and *transcripts:* see Why.
- *Use `macawake start`/`stop` from the skill:* `stop` switches the mode to Off (see [Timer ends in Off](2026-11-24-timer-ends-off.md)), which would undo a user's Calendar mode. Holds leave the mode alone.
- *`hold` without a time limit (until the session closes):* the Claude desktop app keeps sessions open for days, so a forgotten `release` would keep the Mac awake all that time.
- *Publishing an npm package of our own:* not needed, because `npx skills` reads the repo directly. It would also be one more thing to release and keep in step.
- *A `macawake install-skill` command* that copied the skill bundled in the app into each agent's folder, for people without Node.js. It was built on this branch and then removed: it duplicated the standard `npx skills add` and kept two copies of the skill. People running coding agents almost always have Node.js.
- *An in-app "Install skill" button:* a UI change that would need new screenshots, for a one-time step. It can come later.

## Files

- `skills/macawake/SKILL.md` (new).
- `Helper/macawake-cli.sh`: `hold [minutes]`, `release`, `owner_pid`.
- `Sources/MacAwake/URLCommand.swift`: `hold` takes an optional `minutes`.
- `Sources/MacAwake/ProcessHolds.swift`: per-hold expiry, and re-adding extends it.
- `Sources/MacAwake/AwakeController.swift`: passes the limit through.
- Tests: URL parsing, the time limit and extending, and a controller hold with minutes in Off.
- `Tests/MacAwakeTests/ProcessTests.swift`: fixes a flaky test. `testSampling` and `testChildrenCountTowardParent` gave `yes` 0.5 s of real time against a 30 s clock step, so they needed about 60 % of a core and failed on a busy CI runner (once on this PR, and earlier on another branch). They now take up to five 1 s samples against 10 s steps, which passes at 10 % of a core.
- `docs/features/ai-agents.md` (new feature page). It reuses `run.png`, because an agent's hold shows exactly as a `macawake run` hold does ("Awake for a command · While claude runs"), so no new screenshot was needed. The agent material moved there from `run-a-job.md`.
- `README.md`: a top description naming calendar, AI agents and apps; a "Let your AI agent control MacAwake" section with plain steps that links to `TECHNICAL.md` for the command; the AI-agents cell first in "What it can do", with the table reflowed so no cell is empty; and "How MacAwake tells when an app is working".
- `TECHNICAL.md`.

## Verified / not verified

- ✅ The CLI on Linux with a fake `open`:
  - `hold`, `hold 90` and `release` from a process named `fakeagent` sent `hold?pid=<its pid>&minutes=60|90` and `release?pid=…`
  - bad arguments exited 2
- ✅ From a real Claude Code session's Bash tool, `macawake hold 5` resolved to the `claude` process.
- ❌ Not built or tested on macOS: written in a Linux container without Swift or Xcode. Run `./build.sh` and `./scripts/coverage.sh` before merging.
- ❌ Not checked:
  - `npx skills add dylannlaw/MacAwake` itself (not run here; discovery of `skills/<name>/SKILL.md` and the `-g`/`-a` flags come from the tool's README and docs)
  - that Claude Code or Codex picks up the skill and follows it during a real long task
  - whether Claude Code's or Codex's sandboxed command modes allow `open -g macawake://…` (if blocked, the skill says to carry on)
  - the panel during an agent hold
- No UI change, so no screenshots were retaken.

## Follow-ups

- An **Install for Claude Code** item in the panel's ⋯ menu.
- Show the time limit in the panel ("While claude runs · until 4:10 PM").
