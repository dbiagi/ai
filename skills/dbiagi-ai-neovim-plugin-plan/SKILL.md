---
name: dbiagi-ai-neovim-plugin-plan
description: Use when planning or scoping Neovim Lua plugin work — building a brand-new plugin or adding a feature/change to an existing one — before writing any implementation code.
---

# Neovim Plugin Planning

## Overview

Planning workflow for Neovim Lua plugin work, covering both brand-new plugins and features/changes to existing ones. Keeps designs testable (logic separated from presentation) and aligned with Neovim plugin community best practices before any code gets written.

## When to use

- Starting a brand-new Neovim plugin from scratch.
- Adding a feature or making a change to an existing Neovim plugin.
- Not for Neovim config/dotfiles tweaks that aren't plugin development.

## Workflow

1. Read [docs/best-practices.md](docs/best-practices.md). Its constraints (initialization, keymaps, lazy-loading, config, testing) apply to every step below.
2. **New plugin?** Skim [docs/new-plugin.md](docs/new-plugin.md) now for context. Its repo-setup step (cloning the template) doesn't run yet — that happens after brainstorming, in step 5.
3. Check for prior art: search for existing plugins that already solve this problem (e.g. GitHub, awesome-neovim). Surface what you find to the user before designing — it should shape scope, not show up as a footnote after the design is done.
4. **REQUIRED SUB-SKILL:** Use `superpowers:brainstorming` to nail down requirements and constraints, and to compare at least two architectural approaches, before settling on a design. Ask clarifying questions rather than assuming.
   - Keep logic testable: separate pure logic from the presentation/UI layer (e.g. when building on the snacks API, put the feature logic in one file and the UI wiring in another).
   - Suggest a simpler or more idiomatic Neovim-native approach if you see one, even if it differs from what the user asked for.
5. **New plugin?** Now run the repo-setup steps in [docs/new-plugin.md](docs/new-plugin.md): clone the template, `git init`, list boilerplate files to delete and confirm with the user before deleting.
6. **REQUIRED SUB-SKILL:** Use `superpowers:writing-plans` to turn the brainstormed design into a written plan.
7. Planning ends here. Hand off to `superpowers:executing-plans` or `superpowers:subagent-driven-development` to implement the plan.

## Common mistakes

- Jumping to a design before brainstorming or asking clarifying questions.
- Treating an existing plugin that covers the same need as a footnote instead of using it to scope the work up front.
- Skipping docs/best-practices.md and reinventing an anti-pattern it already covers (forced `setup()`, `matchadd()` instead of extmarks, no `<Plug>` mappings, no LuaCATS types).
