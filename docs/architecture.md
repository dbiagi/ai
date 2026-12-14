# Architecture

## Overview

The repo holds instructions for AI assistants, not an application. There is no build, package manifest or runtime.

- **Skills** (`skills/<name>/SKILL.md`): Markdown with YAML frontmatter, loaded on demand by Claude Code and other harnesses. Some bring supporting files.
- **Tech**: Markdown, Bash with `jq` and `curl`, one HTML/vanilla JS template, GNU Make.

## Skills

| Skill | Purpose | Needs |
|---|---|---|
| `dbiagi-ai-analyse` | Writes a baseline knowledge base in the target repo's `docs/` | An Explore subagent |
| `dbiagi-ai-brainstorm` | Runs `superpowers:brainstorming`, analysing the repo first if needed and saving its docs to `docs/specs/` | superpowers plugin |
| `dbiagi-ai-neovim-plugin-plan` | Plans Neovim Lua plugin work before any code | superpowers plugin |
| `dbiagi-ai-financial-radar` | Compares FIIs and stocks using only B3 data | `curl`, `jq`, B3 public endpoints |
| `dbiagi-ai-upcoming-events` | Lists a city's cultural events; can publish a page and send its link to Discord | `jq`, `curl`, web access, `claude-artifacts` MCP server |

```mermaid
flowchart LR
  brainstorm[dbiagi-ai-brainstorm] -->|repo not analysed| analyse[dbiagi-ai-analyse]
  brainstorm --> sb[superpowers:brainstorming]
  nvim[dbiagi-ai-neovim-plugin-plan] --> sb
  nvim --> sw[superpowers:writing-plans]
  sw --> se[superpowers:executing-plans or subagent-driven-development]
```

The remaining skills are independent, and skills share no code.

## Installation

`make install-skills` symlinks every directory under `skills/` into both `~/.agents/skills` (other harnesses) and `~/.claude/skills` (the one Claude Code reads).

- Both target directories must exist; otherwise it stops before linking anything.
- A destination that exists and is not a symlink is skipped with a warning.
- Links are absolute, so edits here are live without reinstalling, but moving the repo breaks them.
- Links to renamed or deleted skills are not removed.

## Upcoming events data flow

```mermaid
flowchart TD
  check["send-link.sh --check<br/>(only if Discord was requested)"] --> src["sources/&lt;city&gt;-&lt;uf&gt;.md"]
  src --> collect[Collect and confirm events on the web] --> tables[Tables in the session]
  tables -->|page or Discord requested| json[Agenda JSON]
  json --> build["build-page.sh + template/agenda.html"] --> art[claude.ai artifact]
  art -->|Discord requested| send["send-link.sh &lt;url&gt;"] --> discord[Discord webhook]
```

| Script | Input | Output | Exit codes |
|---|---|---|---|
| `build-page.sh <out.html>` | Agenda JSON on stdin | HTML file; artifact title on stdout | 0 ok, 2 invalid input or usage |
| `send-link.sh --check` | `DISCORD_EVENTS_WEBHOOK_URL` | Checks dependencies and the URL's format; no network call | 0, 2, 3 webhook missing or invalid |
| `send-link.sh --preview <url>` | Agenda JSON on stdin | Message on stdout; sends nothing | 0, 2 |
| `send-link.sh <url>` | Agenda JSON on stdin | Sends, and prints a copy | 0, 2, 3, 4 send failed |

`build-page.sh` is the validator of the agenda. `send-link.sh` uses only city, filter and period.

## Design decisions

- **Discord receives only a link.** The page reads better than embeds did.
- **One page per city, filter and period.** The artifact's exact title is its identity, so the same request updates the same page.
- **No events is not a failure.** Nothing is published or sent, and an unattended run ends in success. If no source opened, that is a failure.
- **Failed sends are not repeated**, because the message may have arrived. The only retry is one after a rate limit (HTTP 429).
- **B3 is the only source in `financial-radar`**. Metrics B3 does not publish are left out, not estimated.
- **`dbiagi-ai-analyse` writes fixed filenames** so other skills can tell whether a repo was analysed.
- **Skills are symlinked into two directories**, since Claude Code reads only `~/.claude/skills`.
