---
name: workspace
description: Open or join a workspace in the user's agent repo for a multi-step task run from another repo, such as an investigation, design doc, research, or multi-agent work. Use when a task needs notes, artifacts, or coordination between agents beyond one reply, or for "/workspace <title>", "start a workspace", or "set up a scratch dir".
argument-hint: "[title]"
---

# Workspace

A workspace keeps one task's notes, artifacts, and agent coordination in an Obsidian vault folder.

## Path

`$AGENT_WORKSPACE/<repo>/<component>/YYYY-MM-DD-HHmm-<title>/`
- `$AGENT_WORKSPACE`: the workspace root. Read it from the shell; when it is unset, use `~/src/agent/workspace`.
- `<repo>`: the repo or project name (`basename "$(git rev-parse --show-toplevel)"`).
- `<component>`: optional child of a repo in a monorepo or large project 
- `YYYY-MM-DD-HHmm`: when the task started, in local 24-hour time (`date +%F-%H%M`).
- `<title>`: name of the document

When a lead agent or user names an existing workspace, join it rather than opening another. When you
join, read the index note's Status and Next before you do anything else.

## Layout

```
YYYY-MM-DD-HHmm-<title>/
  YYYY-MM-DD-HHmm-<title>.md: the index note, named after the folder.
  report.md: the full result, when it outgrows the index note.
  DECISIONS.md: binding decisions; only the lead agent writes it
  notes/<letter>-<topic>.md: finished findings, one per question
  scratch/<agent>/: each agent's working files
  figures/<name>.svg: diagrams and charts the notes embed
  scripts/: code that fetches data or draws figures
  data/: raw fetches and derived intermediates
  archive/: superseded drafts and reports
```
- Keep the top level to the index note, `report.md`, `DECISIONS.md`, and the folders. Top-level Markdown is what the user reads.
- Keep one `report.md`. To replace a version, move the old one to `archive/` with a date suffix.
- Put bulk output in `data/`: log dumps, metrics series, query results, cloned source. Add other folders only when the task needs them.
- Write every document in Markdown. A standalone HTML page is fine as an extra view of a Markdown document, but never as its only copy.
- Write each paragraph and each list item on one line, and let the editor wrap it. Tables, code blocks and frontmatter keep their own line structure. Don't copy the 80-column wrapping that some repo docs use.

## Index note

```markdown
---
created: 2026-11-06
updated: 2026-11-07
agent: claude-code
status: active
summary: Why request latency doubled after X, and the fix.
sessions:
  - ${CLAUDE_SESSION_ID}
tags:
  - investigation
related:
  - "[[Another related note]]"
---

# <Title>

What was asked, by whom, and the repo it concerns.

## Status

- [ ] An open item, with its evidence link.
- [x] A finished item, with what was done.

## Summary

The answer, with its evidence and open questions. This is the short brief the user reads first.

## Next

What happens next. While the task stays open, end with a prompt that a fresh session can run to continue, using the workspace's absolute path:

> Continue the request latency investigation in ~/src/agent/workspace/<repo>/2026-11-06-0123-<title>/. Read the index note, then...

## Files

- [report.md](report.md): the full report.
- [DECISIONS.md](DECISIONS.md): decisions taken with user.
- [a-latency-and-slo](notes/a-latency-and-slo.md): query duration and SLO by hour.
- [b-instances](notes/b-instances.md): instance roles over time and the cause of the restart.

## Log

- 2026-11-06: Opened, notes a and b started.
- 2026-11-07: Root cause confirmed.
```

### Frontmatter

- `status`: `active` while agents work, `blocked` while the work waits on the user or an outside dependency, and `done` when the report is final. Update it whenever the state changes.
- `summary`: one plain sentence saying what the workspace answers. Rewrite it when the scope changes.
- `updated`: the date you last rewrote Status or Summary.
- `sessions`: the session IDs of every agent that worked here. When you join, append your `${CLAUDE_SESSION_ID}`.
- `tags`: the kinds of work, such as `investigation`, `design`, `plan`, `research`, or `review`.
- Write dates as `YYYY-MM-DD` and times as `HH:MM` with a time zone.

### Sections

- **Status** is a snapshot. Rewrite it each time you report progress, stamp it with the time, and move finished items from open to done. Skip it for a one-shot task that ends in one session.
- **Summary** is the current summary or answer, never a history. When a finding changes, rewrite the bullet it changes. Don't add a dated bullet under the old one. Keep it to one screen. When it grows longer, move the detail to `report.md` and leave the summary.
- **Next** is required until `status` is `done`.
- **Files** lists the top-level files first, then each note with one line on what it answers. Link folders like `data/` and `scripts/` from the notes that use them, not from here.
- **Log** gets one dated line per milestone, newest last: a phase finished, prototypes made, a PR opened, etc. Decisions themselves go in `DECISIONS.md`. The log only says one was taken.
- **Before you end a session**, update `status` and `updated`, rewrite Summary, and add a Log line. If the task is still open, rewrite Status and Next too.

## Report shapes

Use the shape that fits the work. Mix them when a task is more than one kind, such as an investigation that ends in a plan.

**Investigation**

- **Cause:** what happened, with the number that shows it.
- **Mechanism:** how the cause produces the symptom.
- **Scope:** why here and not elsewhere, and what was ruled out.
- **Fix:** the fixes in order and where.
- **Open:** questions the evidence doesn't settle.

**Plan**

A baseline table of the current numbers with their sources, then one subsection per unit of work

```md
### Unit 1. Share the Dockerfile's dependency layers

Why, in two or three sentences with evidence.

- Change: what the PR does.
- Check: what observable result proves it worked
- Expected gain: the estimate and how sure it is.
```

End with the order of the units and what depends on what.

**Design**

- **Decision:** the chosen shape in a few bullets, with a figure.
- **Alternatives:** what else was weighed, and why it lost.
- **Sequencing:** the order the work ships in.
- **Open:** questions left for implementation.

**Research**

- **Answer:** the direct answer to the question asked
- **Findings:** the supporting points, each linked to its note.
- **Gaps:** what the sources don't cover.

## Notes

Each note answers one question. Name it `<letter>-<topic>.md`: the letter is the agent's role or the order it started in, and the topic says what it covers.

```markdown
---
summary: whether service A p90 broke the SLO after X
---

# <topic>

**Question:** Did service A p90 break the SLO after X, and where?
**Answer:** Yes, between 11:00-13:00 EST, p90 went from 5ms to 85ms
**Confidence:** verified
**Status:** done
```

`Confidence` is `verified` (checked against data or code), `likely` (consistent evidence, not checked directly), or `guess`. `Status` is `in progress`, `done`, or `superseded by <note>`. Keep the rest of the note to the evidence: queries, links, tables, and reasoning.

A correction updates the note it corrects and says what changed. It doesn't become a new note.

## Scratch

Each agent works in its own `scratch/<agent>/` folder, named by the same letter or role as its notes, such as `scratch/a/` or `scratch/lead/`. It holds drafts, intermediate checks, reviews of other agents' work, and replies to them. No other agent writes there, so parallel sessions never collide.

- When a scratch file settles a question, fold the answer into a note: write a new one, or update the note it bears on. Leave the scratch file where it is.
- Address a review or reply to its target in the file name, such as `scratch/b/review-of-a-code-facts.md`. The target agent reads it and updates its own notes.
- Put data in `data/` not in scratch.
- Never link scratch files from the index note.

## Figures

Draw a figure for any architecture changes or when it shows something a table or prose cannot, such as a request path, a timeline, or a series over time. Save each as a standalone SVG in `figures/` and embed it with a relative Markdown image:

```markdown
![Permit lifetime of concurrency cap](figures/permit-lifetime.svg)
```

- Make the SVG self-contained: a `viewBox`, a `<title>` and `<desc>`, no `<script>`, and no external fonts, images, or stylesheets.
- Make it readable in light and dark themes: set colors in an internal `<style>` with an `@media (prefers-color-scheme: dark)` block.
- Keep the data in the figure. When a script draws it from data in `data/`, keep the script in the workspace so the figure can be redrawn.

## DECISIONS.md

Only the lead agent writes it; other agents propose decisions in their notes. Give each decision its own heading, newest last:

```markdown
## Feature deferred (2026-11-01)
- **Context** What forced the choice.
- **Options** What was weighed.
- **Choice** What was chosen, by whom, and where: "User, in session: `"yeah let's punt"`.
- **Rationale** Why.
- **Revisit when.** The evidence that would reopen it.
```
