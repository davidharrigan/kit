# Repo docs

Rules for pages under `docs/`, READMEs, and ADRs. The readers are the user and agents working in the repo. An agent often reads one retrieved section without the rest of the page.

## Give the page one job

Pick the shape that matches what the reader came to do:

- **Tutorial:** teach through a complete, guided build. Give prerequisites, sequential steps, a visible result after each step, and next steps.
- **How-to:** help a reader who knows the system finish one task. Lead with the supported path; put alternatives and failure cases after it.
- **Reference:** serve lookup. Use exact names, types, defaults, and limits in consistent tables, in a predictable order: alphabetical, by task, or by surface.
- **Concept:** explain how or why something works: the mental model, its boundaries, and the tradeoffs. Link to the how-to for the steps.
- **ADR:** record one decision: context, options, choice, and consequences.

Create a page only when all of these hold:

- The reader has a distinct goal or question.
- The content does not fit the existing page that owns the topic.
- The page has enough substance to stand alone.

Otherwise add a section, an example, or a link to the page that owns the topic.

## Review the page, then each paragraph

**The page.** Name its shape in one sentence; the shape sets every section's depth. Then test each section: does a page of this shape need it, and does it belong in this file or another? A section that fails moves or goes before you touch its prose. A tutorial, how-to, or concept reads as a progression: if two sections swap with no loss, fix the order or merge them.

**Each paragraph,** tightest test first:

1. **Durability:** will it still be true after the next unrelated change? "Currently 3 jobs" or a nightly run ID is evidence, not documentation. State the durable claim and link the proof.
2. **Source of truth:** is the fact defined somewhere the reader can reach, such as the code, a config file, or `git log`? Link it instead of copying it.
3. **Altitude:** does it tell the reader something they couldn't get by reading the source? Delete it, then ask whether a reader doing a real task now fails or decides wrong. If not, leave it deleted.
4. **One mode:** is it reference, how-to, or explanation? A reference table that grows a how-we-decided story is mixing modes; the history belongs in an ADR.

| Content                                   | Home                               |
| ----------------------------------------- | ---------------------------------- |
| what it is, and why it is shaped this way | the doc                            |
| the exact flags, keys, paths, and values  | the config or code, cited by path  |
| why this line and not the obvious one     | a comment beside that line         |
| what changed and what it fixed            | the commit message and the PR body |
| the measurements behind a decision        | the ADR, as one figure, not a dump |

## Density

- The first sentence is content. Open with what the thing is and where it lives or what it talks to: "The sync job copies each user's settings from the database to object storage."
- Keep one fact per paragraph, in one to three sentences.
- State each fact in full once, on the page that owns it. Elsewhere, give the one line the reader needs and link to the owner.
- When a table lists options or outcomes, delete the prose that described them.
- Name exact values: commands, field names, paths, and error strings.

## Self-contained sections

- Lead each section with its key fact.
- Repeat the full noun in key statements, so a sentence still makes sense when the paragraph before it is missing.
- Write headings that work as search results: each says what its section answers.

## Diagrams

- Draw a diagram when the subject is shaped like a graph and prose would make the reader hold four or more relationships at once: fan-out and fan-in, a call path across a process boundary, a protocol between three or more parties, or a state machine. Use a numbered list for three steps or fewer and a table for a flat taxonomy.
- Put one sentence under each diagram stating its takeaway. The diagram shows structure; the sentence gives the point.
- Use an embedded Mermaid block or a standalone SVG file next to the page. Give an SVG its own background so it reads in light and dark themes. Text-art diagrams in code blocks don't render well.
- Label every edge with what it means. Use a box or subgraph only for a real boundary, such as a process or a storage tier.

## Mechanics

- Link between docs with relative paths, resolved from the current file.
- Use one `#` per file; sections start at `##`.
- Tag every fenced block with a language.
- Match the line wrapping of the file you are editing. Never reflow a whole file inside an unrelated change; it buries the real diff.
- Run the repo's own formatter and link checks before committing. Find them in its justfile, Makefile, package.json, or CI config.
