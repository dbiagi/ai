# Current state

Timeline of the repo, newest first. Add an entry after each feature or fix.

## Timeline

| Date | Change |
|---|---|
| 2026-12-13 | Moved to a new repository with a fresh git history; Gems removed, only skills remain |
| 2026-12-13 | `upcoming-events`: source list for Tupã/SP added |
| 2026-12-13 | Unused `task-create`, `task-plan` and `task-execute` removed; README lists every skill; `CLAUDE.md` imports `AGENTS.md` |
| 2026-12-13 | Baseline knowledge base created in `docs/`, with `AGENTS.md` pointing to it |
| 2026-12-13 | `upcoming-events`: Discord receives only the page link; one page per city, filter and period |
| 2026-12-13 | `upcoming-events` added; skills are installed in both `~/.agents/skills` and `~/.claude/skills` |
| 2026-12-10 | Install target moved to `~/.agents/skills` |
| 2026-11-30 | `analyse`: `current-state.md` and the feedback loop added |
| 2026-11-26 | `analyse` simplified to one subagent; installation switched to symlinks; superpowers plans and specs removed from git |
| 2026-09-22 | `financial-radar` uses only B3 data |
| 2026-08-05 | `analyse`, `brainstorm`, `financial-radar` and `neovim-plugin-plan` added |
| 2026-06-17 | `task-create`, `task-plan` and `task-execute` added |
| 2026-06-10 | First commit |

## Known issues

Found by reading the files on 2026-12-13. Remove each one when it is fixed.

**Affects results**

- `dbiagi-ai-brainstorm` treats a repo as analysed if `docs/` has project context, while `dbiagi-ai-analyse` says to check for its filenames.
- `dbiagi-ai-analyse` says "exactly these four files" but lists five, does not list `current-state.md` among them, and does not say what to do when the files already exist.
- `dbiagi-ai-neovim-plugin-plan`: `docs/new-plugin.md` deletes files based on the plan, but runs before the plan is written.
- `upcoming-events`: the page title leaves out the state, so two cities with the same name, filter and period would share one page.

**Documentation**

- `dbiagi-ai-brainstorm`'s description says `superpowers:brainstorm`; the skill is `superpowers:brainstorming`.
