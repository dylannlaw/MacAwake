# A shorter README

## Summary

**Get started** now says to allow notifications as well as calendar access. The rest of the README is much shorter, with detail left to the feature pages.

## Why

The request: Get started didn't mention that notifications need to be allowed, and the README was overwhelming.

## Design

The README repeated its feature pages, and covered the AI agent feature three times. Each cut detail is on a page the README links to.

- **Why MacAwake?** is two short paragraphs; the bullets repeated the feature table.
- **Using MacAwake:** the long Settings bullet is one sentence linking to `settings.md`. The update and notification bullets are gone (table, Good to know and Get started cover them).
- **AI agents** and **Shortcuts or scripts** are short subsections of Using MacAwake. Their headings are unchanged, so links to them still work.
- **How MacAwake tells when an app is working** is gone; `watched-apps.md` already explained it, and now also has the privacy line.
- **Good to know** keeps the safety warning and one line per topic. The lid-closed thresholds, heat pause, Apple-menu Sleep and crash recovery are in `lid-closed.md`.
- **Contributing** and **Technical details** are one section.

**Options considered and not picked**
- *Removing Using MacAwake and Good to know:* already rejected in [feature pages](2026-11-24-feature-pages.md), because the README must work without clicking through. Both stay, shorter.
- *Removing or collapsing the feature table:* it's how people see what the app does, and `AGENTS.md` requires a cell per feature.

## Files

- `README.md`, `docs/features/watched-apps.md`, `docs/README.md`, this note.

## Verified / not verified

- ✅ The code asks for both permissions at launch of the installed app (`AwakeController.init`).
- ✅ Relative links and heading anchors in the README, `TECHNICAL.md` and the feature pages resolve.
- ✅ Nothing else in the repo links to the three removed headings (older change notes aside).
- ❌ Not checked how it renders on GitHub, or the macOS prompts on a fresh install.
- No screenshots retaken: the panel didn't change.
