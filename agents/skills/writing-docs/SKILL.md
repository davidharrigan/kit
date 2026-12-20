---
name: writing-docs
description: Use when writing or editing Markdown in this repo — docs/, ADRs, README, CONTEXT.md, AGENTS.md, skills and subagents, or a PR or issue body.
---

# Writing Docs

## 1. Verify before you assert

Every claim about behavior, CI, commands, or file layout traces to a source that makes it true and you cite it — usually a repository file (the code, the `Justfile`, a workflow YAML), but a first-party URL, API or CLI output, or an explicitly dated observation is authoritative too when no repo file owns the fact (a GitHub ruleset, `--version` output, "verified on macOS 2026-08-13"). Open the source. Do not infer it from another doc, which may already be wrong: a plausible claim inferred from a stale doc — that branch protection requires only the `ci` job, say, when the ruleset actually names three — reads as fact and lives on `main` until a correction commit. The requirement is a cited, checkable source — not necessarily a repo path.

Cannot find the source? Write what you observed, not what you assume: "verified on macOS", "not re-verified against the Windows artifact". Stated uncertainty is useful; invented confidence is a future correction commit.

**Cite the path; do not transcribe its contents.** The run ID, the byte count, the hit rate to two decimals, the job duration — that was the evidence for the claim, not the claim, and it is stale the day after you paste it. A number belongs in a doc only when the reader must act on it (a pinned version, a cache ceiling), and then it appears once.

## 2, Composition

- **Omit needless words.** Cut `the fact that`, `in order to`, `there is/are`.
- **Active voice.** "`import_assets_impl` walks the folder", not "the folder is walked".
- **Positive form.** Assert what happens; the noncommittal sentence teaches nothing.
- **One topic per paragraph,** opening with its topic sentence.
- **Name a heading for the job it does, in the reader's words** — `What gates a merge`, not `Overview` or `Details`. A generic or filler heading is empty scaffolding; if you can't state the job in a few words, the section doesn't have one yet.
- **Express coordinate ideas in parallel form** — list items and table cells especially, where a broken pattern reads as a difference in meaning.
- **Emphatic word last.** End on what the reader must remember.
- **Vary sentence length.** Don't string together loose two-clause sentences.
- **Lead with the command or the code, explain after.** A fence the reader can run beats a paragraph describing it.
- **Prefer a table to three parallel paragraphs.** Sentences that share a shape are rows.
- **Expand an acronym on first use** — spell it out with the short form in parentheses, then use the short form: `Media Source Extensions (MSE)`, then `MSE`. Skip only what every reader already knows (`URL`, `API`, `SQL`). These docs lean on video-domain jargon (MSE, NLE, MLT) the reader is not expert in — gloss it.

## 3. Length and altitude

Length is not the limit; altitude, durability, and shape are — never count lines. Judge in two passes, document then paragraph, because a doc can pass every paragraph test below and still be the wrong sections in the wrong order.

**Pass one: the whole document.** Three checks:

1. **Name the kind and breadth in one sentence** (overview, how-to, reference, ADR) — it sets every section's depth budget. An overview like `ci.md` can't carry a section at reference depth.
2. **Test each section for membership** — does a doc of this kind need it, and does it belong in _this_ file or another? A section that fails either moves or dies before you touch its prose.
3. **Order the sections as the kind warrants.** A **narrative** kind (overview, how-to, explanation) must read as a progression — if two sections swap with no loss, fix the order or merge. A **reference** (schema, API surface) instead needs a predictable navigable order — alphabetical, by task, by surface — not a story.

**Pass two: each paragraph,** tightest test first.

1. **Durability** — will this fact still be true after the next unrelated PR? A nightly run ID, a byte count, an sccache hit rate, "currently 3 jobs" — shelf life of one CI run. That is evidence, not documentation: state the durable claim and link the run or dashboard for the proof.
2. **Source of truth** — is this defined authoritatively somewhere the reader can reach: the workflow YAML, the code, `git log`, a dashboard? Name it and link it — don't transcribe (§1). The ban is on duplicating a value that has an authoritative, reachable home to link; a deliberately curated reference whose surface has no single such source is documentation, not transcription.
3. **Altitude** — does this paragraph sit above the altitude of the config or code, telling the reader something they could not get by reading the source? The delete-test: delete it, then ask whether a reader doing a real task now fails or decides wrong. If not, it was decoration; leave it deleted.
4. **One mode** — is this paragraph reference, how-to, or explanation? A reference table growing a how-we-decided narrative is mixing modes, and the history belongs in an ADR. Mode-mixing is how append-driven docs sprawl.

A `<details>` collapsible hides verbosity rather than removing it, so reach for it only as a last resort — after the material has found no authoritative home to link (§1) _and_ survived the delete-test, proving it must live in-file.

| Content                                   | Home                                      |
| ----------------------------------------- | ----------------------------------------- |
| what it is, and why it is shaped this way | the doc                                   |
| the exact flags, keys, paths, and values  | the config or code, cited by path         |
| why this line and not the obvious one     | a comment beside that line                |
| what changed and what it fixed            | the commit message and the PR body        |
| the measurements behind a decision        | the ADR, as one figure — not a transcript |

**Editing an existing doc: revise in place.** Rewrite the section that already owns the topic so the doc reads as though it always said this. Appending a section per change is how `docs/ci.md` sprawled, each addition correct on its own. A docs diff with no deletions is the smell.

## 4. Diagrams

**When a diagram earns its place.** The subject is shaped like a graph, and prose would force the reader to hold four or more relationships at once: fan-out/fan-in, a call path crossing a process or crate boundary, an ordered protocol between three or more parties, a state machine. It does not earn its place for a linear sequence of three or fewer steps (numbered list), a flat taxonomy (table), or anything the adjacent prose already says. Apply the delete-test (§3): delete the diagram; if nothing is lost, it was decoration.

**Every diagram carries one sentence beneath it stating the takeaway.** The diagram shows structure; the sentence supplies the point.

The type-selection table (which relationship gets which mermaid type), the drawing rules, worked examples of every type, and a bad-vs-good pair live in [DIAGRAMS.md](DIAGRAMS.md).

## 5. Words and phrases to avoid

Fix the word:

- `less` (quantity) vs. `fewer` (number); `different from`, not `different than`.
- `affect` (influence) vs. `effect` (result); `data` is plural.
- Cut filler nouns: `case`, `nature`, `factor`, `feature`, `aspect`.
- Don't over-intensify: `very`, `certainly`, `literally`.
- `while` means "during the time that", not `and`/`but`/`although`.
- `however` meaning "nevertheless" shouldn't lead the clause.
- Don't announce that something is `interesting` — make it so.

Delete and rewrite outright:

- `simply`, `just` (as in "just run …"), `obviously` — they tell the stuck reader the fault is theirs.
- `note that`, `it should be noted`, `as mentioned above` — say the thing, or link to where it was said.
- `leverage`, `utilize` — `use`.
- `robust`, `seamless`, `powerful` — replace with the measurement, or delete.
- `may or may not`, `generally speaking`, `should work` — hedges that dodge commitment; verify (§1), then commit or name the gap.
- "In today's rapidly evolving landscape", `game-changer`, `cutting-edge`.
- `currently`, `now`, `new`, `soon`, `at the time of writing` — time-anchored words rot as the code moves; state the behavior plainly, or pin to a version (`since Tauri 2`) when the boundary is real. Never pre-announce unshipped work — write `deferred`, not `coming soon`.
- Generic throat-clearing that delays the point, and a closing recap that adds nothing.

## 6. Mechanics

- **Link between docs with relative paths, resolved from the current file:** `[testing](testing.md)`, `[ADR 0006](decisions/0006-backend-timeline-undo-redo.md)`, section anchors as `architecture.md#ffmpeg` — from another `docs/` file, not `docs/architecture.md#ffmpeg`, which would resolve to `docs/docs/architecture.md`. `just conventions` fails on a relative link whose file or heading anchor doesn't exist.
- **One `#` per file;** sections start at `##`.
- **Tag every fenced block with a language** — `rust`, `ts`, `sql`, `bash`, `mermaid`.
- **Match the wrapping of the file you are editing.** `.prettierrc` sets no `proseWrap`, so prettier preserves the line breaks you write and enforces nothing. The repo is inconsistent by file: the ADRs and `.github/pull_request_template.md` hard-wrap near 80 columns, `docs/architecture.md` runs past 400. Never reflow a file wholesale inside an unrelated change — it buries the real diff.
- **Merge `origin/main` before running `node scripts/check-conventions.mjs --base origin/main`.** Its ADR-ordering check diffs `merge-base(origin/main, HEAD)..HEAD`, so on a stale branch a file you restored to main's newer version still counts as changed, and an ADR PR fails as merging with code. Run `git fetch origin && git merge origin/main` first.
- **Resolve an index-table conflict by keeping every row.** Parallel spec or ADR PRs each add a row to the index in `docs/specs/README.md` or `docs/decisions/README.md`; keep both sides in number order, then re-run prettier to realign the table.
- **Run `just fmt-check-frontend` before committing** (needs `pnpm install` first). It is `prettier --check` over the whole tree, `docs/**/*.md` and ADRs included, which is why an unformatted docs file can turn every PR red (#67). `.prettierignore` excludes `.claude/`, `.agents/`, and `.codex/`.

## 8. Quality gate

- [ ] Every claim cites a source you opened — path, first-party URL, command output, or dated observation; nothing pasted (§1).
- [ ] No run IDs, byte counts, hit rates, or job durations (§1).
- [ ] Content lives in the file that owns it, duplicating nothing.
- [ ] Kind named; every section belongs here and is ordered for that kind (§3 pass one).
- [ ] Every paragraph durable, not transcribed, above the config's altitude (§3 pass two).
- [ ] Edits revised the owning section, not appended (§3).
- [ ] Every diagram survives the delete-test and carries its takeaway sentence (§4).
- [ ] No prohibited prose (§6).
- [ ] Fences tagged, relative links resolve, wrapping matches the file (§6).
- [ ] `just fmt-check-frontend` is green.

Which paragraph could a reader who knows this system delete without losing anything? Delete it now.

