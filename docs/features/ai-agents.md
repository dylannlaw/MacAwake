# 🧠 Let your AI agent keep the Mac awake

[← Back to the README](../../README.md#what-it-can-do)

AI coding agents such as Claude Code and Codex can control MacAwake themselves. When an agent starts a long task, it keeps your Mac awake. When the task is done, it lets your Mac sleep again. You don't have to guess how long the task will take, start it in a special way, or remember to turn anything off.

<p align="center">
  <img src="../screenshots/run.png" width="340" alt="The MacAwake panel with the mode set to Off. The top says 'Awake for a command' and 'While claude runs, then as before.'">
</p>

## When to use it

- You give an AI agent a big task, such as a refactor, a long test run or a migration, and walk away.
- You run agents overnight or while you're in meetings.
- You'd like to just tell the agent "keep my Mac awake while you do this", or "turn MacAwake off".

## How to set it up

It's a one-time step. You teach your agent how to use MacAwake by adding MacAwake's *skill*: a short set of instructions that agents read.

1. [Install MacAwake](../../README.md#get-started), if you haven't already.
2. Open Terminal, paste this line and press Return:

   ```bash
   npx skills add dylannlaw/MacAwake -g -a claude-code -a codex
   ```

   This adds the skill for Claude Code and Codex. If you use a different agent, leave out the end of the line (`-a claude-code -a codex`) and pick your agents from the list it shows. It needs Node.js, which most people who use coding agents already have. If Terminal says `npx: command not found`, install Node.js from [nodejs.org](https://nodejs.org) first.
3. Start a new session of your agent.

That's it. From then on, the agent decides by itself when a task is long enough to need it. You can also ask it directly.

## What you'll see

- While the agent is working, the top of the panel says **Awake for a command**, with the agent's name, for example "While claude runs, then as before."
- Your mode doesn't change. In the picture above, MacAwake is set to **Off**, and the Mac is awake only because the agent asked.
- As soon as the agent says it's done, MacAwake goes back to the mode you chose.

## Good to know

- **It can't stay on by accident.** Every request from an agent has a time limit (an hour unless the agent asks for more), and it ends anyway when the agent's session closes.
- **The agent only asks.** MacAwake doesn't read anything from the agent, its files or your conversation.
- **It works in every mode**, including **Off**, like [Stay awake while a job runs](run-a-job.md).
- The agent won't change your mode unless you ask it to.
- If MacAwake isn't installed, the agent simply carries on without it.
- Agents without the skill can still be watched: see [Stay awake while apps are working](watched-apps.md).

## Related

- [Stay awake while a job runs](run-a-job.md): the same thing for any long command you start yourself.
- [Stay awake while apps are working](watched-apps.md): MacAwake watches the apps you choose and tells for itself when they're busy.
- [Keep running with the lid closed](lid-closed.md): let the agent keep going after you close a MacBook.
- The [Technical guide](../../TECHNICAL.md#ai-agents-the-macawake-skill) explains the skill and the commands it uses.
