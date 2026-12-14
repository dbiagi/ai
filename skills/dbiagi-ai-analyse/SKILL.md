---
name: dbiagi-ai-analyse
description: Analyse the current repository and generate baseline documentation (structure, conventions, architecture, testing) under docs/. Use directly via /dbiagi-ai-analyse, or let dbiagi-ai-brainstorm invoke it automatically when a repo hasn't been analysed yet.
---

# Analyse

## Purpose

Analyses whatever repository this skill is invoked in and produces a fixed
set of documentation files under that repository's `docs/` folder. 
The directory structure should be as follow:

| Directory      | Purpose                                                                                   |
|----------------|-------------------------------------------------------------------------------------------|
| docs/          | Store all the repo documentation and change history, this will be the repo knowledge base |
| docs/scope/    | Store documentation related to a specific feature or scope                                |
| docs/learnings | All the learnings and debugging sessions will live here                                   |


The file conventions that should be created in each folder should be as follow:

| File                                     | Purpose                                                                                                        |
|------------------------------------------|----------------------------------------------------------------------------------------------------------------|
| docs/index.md                            | Documentation entrypoint. Contains the reference for the other documentation files and structures              |
| docs/architecture.md                     | Repo broad overview that contains the tech stack, scopes and diagrams that describe briefly how the repo works |
| docs/rules.md                            | Best practices, code guidelines and development constraints                                                    |
| docs/learnings/[learning_description.md] | Every meaningful learning and after a debug session will be stored here                                        |
| docs/current-state.md                    | Current repo state. Every iteration over the feature or fixes should be recorded here, like a timeline         |
| docs/scope/feature_x/index.md            | The index.md will describe the feature and will link to other related documentation inside the feature folder  |

## Trigger

- Invoked directly by the user as `/dbiagi-ai-analyse`.
- Invoked when the user ask the agent to analyse the current repository.

## Output contract

Always write exactly these four files to `docs/` at the root of the target
repo. The set is fixed regardless of project type or size — this
predictability is what lets other skills check "has this repo been
analysed?" by looking for these filenames, rather than inspecting `docs/`
contents heuristically.

- **`docs/index.md`** - reference for the other documentation files.
  Also, it should contain how the feedback loop on the knowledge base should work.
  See the section `Knowledge Base Feedback Loop` for more info.
- **`docs/rules.md`** — naming conventions, formatting/lint config
  summary (`.eslintrc`, `.editorconfig`, `stylua.toml`, etc.), and
  unwritten conventions inferred from sampling representative source files
  (error handling style, comment density, file organization patterns).
  Also best practices, code guidelines and development constraints will be writen here.
- **`docs/architecture.md`** — key abstractions/patterns, how components
  relate, data flow, notable design decisions and their rationale where
  discoverable (comments, docs, commit history).
- **`docs/testing.md`** — test framework in use, where tests live, how
  they're organized, how to run them. If no automated tests exist, this
  file still gets written, stating that plainly.
- **`docs/learnings/index.md`** - in the analysis step nothing will be added here other
  than the index.md explaining how this folder will work.

Files are plain markdown with no required frontmatter. Internal structure
is loose per file — use whatever headings fit that category's content
naturally, not a forced uniform template across all four.

### Knowledge Base Feedback Loop

After an implementation skill finishes, it could be the skills superpowers:executing-plans or implement, or any other 
implementation workflow, the final result should be added in the `docs/current-state.md` file.
If a new rule was added by the implementation put it in its respective file `docs/rules.md`.
If a new feature was added or an existing one was changed, update or create a folder and its files in the `docs/scope/feature` folder.
Same for testing, architecture, learning etc. Every new change aspect should be added in its own designed file.

### Edge cases

- **No tests found** → `testing.md` is still written, stating plainly that
  no automated tests were found.
- **Monorepo / multiple sub-projects** → `architecture.md` calls this out
  explicitly and lists sub-projects; the other three files describe
  conventions/architecture/testing at whatever granularity is genuinely
  shared across the repo, noting per-sub-project differences only where
  they matter, rather than fully documenting each sub-project in
  isolation.
- **Empty or trivial repo** → all four files are still produced; content
  is just short rather than skipped.

## Steps

### 1. Classify the project

Inline in the main thread — no subagent for this step. Look at:

- The README (if present).
- Top-level manifest files: `package.json`, `Cargo.toml`, `go.mod`,
  `pyproject.toml`/`requirements.txt`, a Lua plugin's `*.lua` +
  `plugin/`/`lua/` layout, `*.tf`, etc. — whichever are present.
- The top-level directory listing.

Produce a short internal description covering:

- Language(s) in use.
- Project/framework type (e.g. "Neovim Lua plugin", "Terraform+Ansible
  homelab config", "Node/TS web service").
- Whether the repo looks like a monorepo (multiple independently
  versioned/buildable sub-projects under one root).

Carry this classification forward as `{classification}` — it gets embedded
verbatim into each of the subagent prompts in step 2, so none of them
have to re-derive it independently.

### 2. Spawn Explore Subagents

- Spawn a subagent, with low effort level, to explore and gather findings that will help create the documentation structure described previously.

### 3. Compiling Results

- When the agent finish, gather the findings and star organizing the info in the folder structure defined.
- Link the generated documentation in the docs/index.md so agents can understand the documentation structure.

### 4. Agents file 

- Keep the AGENTS.md file simple so we avoid repeated documentation and drifts between agents file and the knowledge base.
- Explain briefly how the knowledge base works based on info in this skill. 
- Add a reference to docs/index.md in the AGENTS.md so the documentation is discoverable.
