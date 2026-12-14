# Knowledge base

Entry point for the documentation of `dbiagi-ai`, a personal collection of Claude Code skills. Start here, then open only what the task needs.

| File | Read it when |
|---|---|
| [architecture.md](architecture.md) | You need to know what each skill does, how skills depend on each other, or how installation works |
| [rules.md](rules.md) | You are about to add or change a skill or script |
| [testing.md](testing.md) | You need to check a change |
| [current-state.md](current-state.md) | You want the timeline of changes and the known issues |
| [learnings/index.md](learnings/index.md) | You are debugging, or have just finished |
| `scope/<feature>/index.md` | You are changing a feature that has its own folder (none exist yet) |

The instructions a skill follows live in its `SKILL.md`. These docs describe and link to the skills; they do not repeat them. If the two disagree, `SKILL.md` and the scripts are right: fix the doc.

## Feedback loop

When an implementation finishes, whatever workflow produced it, update the knowledge base in the same change:

| What changed | Update |
|---|---|
| Anything | Add an entry to `current-state.md`, and remove known issues that were fixed |
| A convention or constraint | `rules.md` |
| A feature was added or changed | `scope/<feature>/index.md`, created if missing, and link it from this page |
| Dependencies, data flow or a design decision | `architecture.md` |
| How to check the work | `testing.md` |
| A debugging session or surprise worth keeping | A new file in `learnings/` |
