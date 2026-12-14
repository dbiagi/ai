# dbiagi-ai

Personal collection of [Claude Code](https://claude.com/claude-code) skills used across Diego's projects — reusable workflows kept in one place and installed into `~/.claude/skills` and `~/.agents/skills` as needed.

## Structure

### `skills/`

Claude Code skills, each a `SKILL.md` with matching frontmatter (`name`, `description`) that Claude loads on demand.

- **`dbiagi-ai-analyse`** — analyses the current repository and writes a baseline knowledge base under its `docs/`.
- **`dbiagi-ai-brainstorm`** — runs `superpowers:brainstorming` with custom defaults: analyses the repository first if needed, and saves the generated docs in `docs/specs/`.
- **`dbiagi-ai-financial-radar`** — compares Brazilian FIIs and stocks using only official B3 data, to help decide a monthly contribution.
- **`dbiagi-ai-neovim-plugin-plan`** — planning workflow for Neovim Lua plugin work (new plugins or features on existing ones): check prior art, brainstorm, apply Neovim plugin best practices (see its `docs/best-practices.md` and `docs/new-plugin.md`), then hand off to plan-writing and execution.
- **`dbiagi-ai-upcoming-events`** — lists a city's upcoming cultural events from local sources in the session and, when asked, publishes them as a web page (`page`) and posts that page's link to a Discord channel through a webhook (`send to discord`, which implies `page`). Posting needs `DISCORD_EVENTS_WEBHOOK_URL`; `UPCOMING_EVENTS_DEFAULT_CITY` is optional. Outlets per city live in its `sources/` directory.

`dbiagi-ai-brainstorm` and `dbiagi-ai-neovim-plugin-plan` need the superpowers plugin installed and enabled.

## Installing skills

```bash
make install-skills
```

Symlinks every directory under `skills/` into `~/.claude/skills` (read by Claude Code) and `~/.agents/skills` (for other harnesses). Both directories must already exist.
