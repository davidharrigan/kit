---
name: workspace
description: Open or join a workspace in the user's agent repo for a multi-step task run from another repo, such as an investigation, design doc, research, or multi-agent work. Use when a task needs notes, artifacts, or coordination between agents beyond one reply, or for "/workspace <title>", "start a workspace", or "set up a scratch dir".
argument-hint: "[title]"
---

# Workspace

A workspace keeps one task's notes, artifacts, and agent coordination in one folder of the agent repo, where David reads the result in Obsidian.

## Path

`~/src/agent/workspace/<repo>/<component>/<title>/`
- `<repo>`: the repo or project name (`basename "$(git rev-parse --show-toplevel)"`).
- `<component>`: optional child of a repo in a monorepo or large project 
- `<title>`: name of the document

When a lead agent or David names an existing workspace, join it rather than opening another.

## Layout

- `<title>.md`: the index note.
- `DECISIONS.md`: binding decisions with options, choice, and rationale. Only the lead agent writes it; others propose.
- `agents/<session-id>/<role>-<topic>.md`: each agent's findings, reviews, and replies, such as `notes/a-code-facts.md` or `notes/b-review-of-a.md`.
- `figures/<name>.svg`: diagrams and charts the notes embed (see Figures).
- `data/`: raw fetches and derived intermediates (log dumps, metric series, query results). Git ignores it, so put any bulk output here.
- Anything else the task needs: prompts for other agents, scripts.
- `report.md`, `research.md`, `plan.md`, etc - the main content.

Write every document in Markdown. David reads the index note, `report.md`, `DECISIONS.md`, and other top-level Markdown files in Obsidian.

## Index note

```markdown
---
created: 2026-11-06
agent: claude-code
sessions:
  - ${CLAUDE_SESSION_ID}
tags:
  - investigation
---

# Tower Orchestration

What was asked, by whom, and the repo it concerns.

## Files
- [[DECISIONS.md]]: what it records.
- [[report.md]]: the full report.

## Result
The answer, with its evidence and open questions. This is the short brief David reads first.

---

- 2026-11-06: ${CLAUDE_SESSION_ID}
```

- `sessions` lists the session ID of every agent that worked in the workspace. When you join one, append yours: `${CLAUDE_SESSION_ID}`.
- `tags` is optional: lowercase kebab-case kinds of work, such as `investigation`, `research`, `design`, or `review`.
- `related` lists filename-only wikilinks to the wiki pages and Jira notes (`[[DL-123 Fix replica lag]]`) the task serves. It may be empty.
- Write dates as `YYYY-MM-DD`.
- Whenever a new session is added to the workspace, update the front-matter and the bottom list with date and short description (picking up from handoff, plan review, etc).
## Figures

Draw a figure for any architecture changes or when it shows something a table or prose cannot, such as a request path, a timeline, or a series over time. Save each as a standalone SVG in `figures/` and embed it with a relative Markdown image, which renders in Obsidian and on GitHub:

```markdown
![Permit lifetime by pool mode](figures/permit-lifetime.svg)
```

- Make the SVG self-contained: a `viewBox`, a `<title>` and `<desc>`, no `<script>`, and no external fonts, images, or stylesheets.
- Make it readable in light and dark themes: set colors in an internal `<style>` with an `@media (prefers-color-scheme: dark)` block.
- Keep the data in the figure. When a script draws it from data in `data/`, keep the script in the workspace so the figure can be redrawn.
