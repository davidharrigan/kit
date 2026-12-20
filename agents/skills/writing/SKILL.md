---
name: writing
description: Use when writing or editing prose — docs, READMEs, ADRs, AGENTS.md, skills and subagents, PR and issue bodies, notes, guides, essays, and email drafts.
---

# Writing

For repo docs (pages under `docs/`, READMEs, ADRs), also read [references/docs.md](references/docs.md).

## Verify before you assert

Every claim about behavior, commands, CI, or file layout traces to a source you opened: the code, a config file, a first-party URL, command output, or a dated observation ("verified on macOS 2026-08-13"). Never infer a fact from another doc; it may already be wrong, and the wrong claim then reads as fact.

When you can't find the source, write what you observed, not what you assume: "not re-verified on Linux". Stated uncertainty helps the reader; invented confidence becomes a correction later.

Cite the source; don't transcribe it. A run ID, a byte count, or a hit rate was evidence for the claim, and it goes stale the next day. Put a number in prose only when the reader must act on it, such as a pinned version or a limit, and state it once.

## Composition

- **Omit needless words.** Make every word tell; cut redundancies (`the fact that`, `in order to`, `there is/are`).
- **Use the active voice.** "The importer walks the folder", not "the folder is walked".
- **Put statements in positive form.** Assert; avoid the tame, noncommittal, evasive.
- **One paragraph per topic.** Begin with a topic sentence.
- **Keep related words together;** put the emphatic words at the end of the sentence.
- **Express coordinate ideas in parallel form,** especially in list items and table cells, where a broken pattern reads as a difference in meaning.
- **Keep to one tense** in a summary.
- **Vary sentence structure and length;** don't string together loose two-clause sentences.
- **Name a heading for the job its section does,** in the reader's words: `What gates a merge`, not `Overview` or `Details`.
- **Prefer a table to three parallel paragraphs.** Sentences that share a shape are rows.
- **Expand an acronym on first use,** then use the short form: `Media Source Extensions (MSE)`, then `MSE`. Skip what every reader knows (`URL`, `API`).

## Usage

- Serial comma: `a, b, and c`.
- Set off parenthetic expressions with two commas, never one.
- Join independent clauses with a semicolon or a comma-plus-conjunction; never a comma alone.
- An opening participial phrase must modify the subject.

## Show, don't tell

- Lead with the concrete thing: artifact, example, output, anecdote, number, screenshot, or code. A command the reader can run beats a paragraph describing it.
- Explain after the example, not before.
- Use proof instead of adjectives.
- Never invent facts, credibility, or customer evidence.

## Editing existing text

- Pick the smallest change that fixes the problem: correct a fact, tighten a sentence, or reshape a section. Rewrite only when the piece no longer does its job.
- Revise in place. Rewrite the section that owns the topic so the text reads as though it always said this; don't append a section per change. A docs diff with no deletions is a warning sign.
- Every changed sentence fixes a problem with accuracy, clarity, or structure. Leave clear, correct prose alone.
- Preserve the author's meaning, nuance, stated uncertainty, and voice.
- Keep useful detail; a broad summary is not a substitute for it.
- An edit leaves the text the same length or shorter unless it adds content the reader needs.

## Words and phrases to avoid

Fix the word:

- `less` (quantity) vs. `fewer` (number); `different from`, not `different than`.
- `affect` (influence) vs. `effect` (result); `data` is plural.
- Cut filler nouns: `case`, `character`, `nature`, `factor`, `feature`, `along these lines`.
- Don't over-intensify: `very`, `so`, `certainly`, `literally`.
- `while` means "during the time that", not `and`, `but`, or `although`.
- `however` meaning "nevertheless" shouldn't lead the clause.
- Don't announce that something is `interesting`; make it so.

Delete and rewrite:

- `note that`, `it should be noted`, `as mentioned above`: say the thing, or link to where it was said.
- `leverage`, `utilize`: write `use`.
- `may or may not`, `generally speaking`, `should work`: verify, then commit to the claim or name the gap.
- `currently`, `now`, `new`, `soon`, `at the time of writing`: these rot as the code moves. State the behavior, or pin it to a version when the boundary is real. Write `deferred`, not `coming soon`.

## Machine-sounding patterns

Treat these as warnings, not bans. Keep a construction when it is the clearest choice.

- **Inflated importance:** claims that something is pivotal, transformative, or a game-changer. State the consequence with evidence, or cut the claim.
- **Promotional words:** `seamless`, `robust`, `powerful`, `cutting-edge`, `revolutionary`. Say what the thing does.
- **False ease:** `easy`, `simple`, `quick`, `just`, `obviously`. They tell a stuck reader the fault is theirs.
- **Empty analysis:** trailing clauses such as "highlighting…" or "underscoring…" that name no mechanism or consequence.
- **Vague attribution:** "experts agree", "studies show". Name the source or cut the claim.
- **Stock rhetoric:** throat-clearing openers ("In today's rapidly evolving landscape"), "here's why this matters" bridges, self-answered questions, "not X, but Y" contrasts, and colon reveals where the plain statement works alone.
- **Decorative rhythm:** stacked fragments, forced groups of three, repeated sentence shapes, and punctuation used only for emphasis.
- **Mechanical diction:** swollen phrases, stacked hedges, and a new synonym each time for the same thing. Pick the precise term and keep it.
- **Manufactured personality:** fake vulnerability arcs, biography padding that does not move the argument, and invented reactions or opinions.
- **Chatbot residue:** canned praise, offers to continue, "I hope this helps".
- **Weak endings:** a recap, a slogan, or a closing question added to juice engagement. End on the last useful fact or next action.
- **Decorative formatting:** scattered bold, micro-headings, and lists that read better as a short paragraph.

## Process

1. Clarify the audience and purpose.
2. Build a hard outline with one job per section.
3. Start sections with proof, artifact, conflict, or example.
4. Expand only where the next sentence earns space.
5. Cut anything that sounds templated, overexplained, or self-congratulatory.

## Structure

**Technical guides**

- Open with what the reader gets.
- Use code, commands, screenshots, or concrete output in major sections.
- End with actionable takeaways, not a soft recap.

**Essays and opinion**

- Start with tension, contradiction, or a specific observation.
- Keep one argument thread per section.
- Make opinions answer to evidence.

## Quality gate

Before delivering, confirm:

- Every factual claim traces to a source you opened, cited rather than pasted.
- Machine-sounding patterns are gone or deliberate.
- Every section adds something new.
- An edit changed only the sentences that had a problem, in the section that owns the topic.
- Formatting matches the intended medium.
- For repo docs, the checks in [references/docs.md](references/docs.md) pass.

Which paragraph could a reader who knows the subject delete without losing anything? Delete it now.
