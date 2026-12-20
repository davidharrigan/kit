---
name: code-standards
description: Use when planning, designing, writing, fixing, refactoring, or reviewing code, schemas, data models, config, or module boundaries, such as adding a feature or component, fixing a bug, renaming a concept, splitting or merging modules, or reviewing a diff. Holds seven principles for structuring code and concepts (one name per concept, one source of truth, deep modules, generic cores and real seams, no special cases, finishing a change, and rules held by checks), the vocabulary they share, and the point where each one stops.
---

# Code standards

Seven principles for structuring code and concepts, each with the point where it stops. A principle applies where its reason holds, and the reason outranks the wording.

## How to use

1. Read this file in full before you propose a design, write a change, or review one. The principles limit each other, so one read alone misleads.
2. Read the repo's standards file if it exists: the file named in the "Agent skills" block of the repo's `AGENTS.md`/`CLAUDE.md`, or `docs/agents/standards.md` when the block names none. It holds the repo's language and tool rules and may narrow or replace a principle. The repo file wins.
3. When you write, check your design or diff against the principles before you call it done. When you review, judge what the change adds or alters, and name the principle each finding rests on.
4. When two principles pull against each other, follow [When principles pull against each other](#when-principles-pull-against-each-other). When that leaves it open, ask the user with the options and your recommendation. In an unattended run, apply your recommendation and report the conflict, the options, and your choice.
5. When a principle's application is unclear, read its cases in [CASES.md](CASES.md). A case shows one judgment in one situation. It illustrates the principle; it adds no rule.

## Vocabulary

Use these words as defined, so a design note or a finding means the same thing each time.

| Term | Meaning |
|---|---|
| Glossary | The repo's `CONTEXT.md`: each domain term, its one-sentence definition, and the words to avoid for it. |
| Module | Anything with an interface and an implementation: a function, a type, a file, a package, a service. |
| Interface | Everything a caller must know to use a module: its signatures, the order of calls, its errors, its settings. |
| Depth | How much a module hides, measured against what its interface costs to learn. |
| Core | A generic mechanism that several consumers or adapters depend on. |
| Adapter | A module that translates between a core and one outside system. |
| Seam | A place where behavior varies without an edit to the caller, such as an interface with more than one adapter. |
| Extension point | A README entry that records a seam nobody has built: how it works today, the trigger that makes it due, and the change to make then. |
| Mechanism | A general means the code already has for expressing cases, such as a schedule, a filter, or a list of triggers. |
| Fact, view | A fact is what happened or what is true. A view is a grouping, total, or label computed from facts for one reader. |
| Check | A linter rule, type, test, hook, or permission that fails when a rule is broken. |

## 1. One name, one meaning

Each concept does one job and has one name that says what it is, and that name is the glossary's word on every surface: code, schema, config, CLI, API, docs, and UI.

Agents copy the names they read. A vague name spreads, and a concept with two jobs grows a branch in every module that touches it.

- Name a thing so that a reader who sees only the name and its fields can guess what it holds or does. When no honest name comes, the design is unclear: fix the shape before the name.
- A concept whose definition needs "or" between two jobs, or a flag that changes what the thing is, is two concepts. Split it. Two concepts with the same job and the same readers are one. Merge them and name the result.
- Add a new domain concept to the glossary in the change that introduces it.
- Carry a rename to every surface in one change. Stored data migrates, or its stored ids keep their values.
- Before you invent a concept, a data shape, or a vocabulary, look for an established model: a library the repo already uses, then a published standard or protocol. Take its names and structure, and state the reason for each deviation.

Stops where:

- "Or" between variants of one job is still one concept: a trigger that is a schedule, an event, or startup.
- Data consumed from an outside system keeps that system's spelling where it enters and is translated inside. A model the code adopts keeps its source's names, and they become the glossary's words. Where the glossary already has a word for the thing, the domain's word stays and the mapping is recorded.
- One word may mean different things in different areas. Each meaning gets its own glossary entry, and a use says which meaning it has only where its area leaves that unclear.
- A rename leaves accepted designs as written. The glossary lists the old word under the words to avoid.
- Look for an established model when the concept will be stored, cross a module or process boundary, or enter the glossary. A one-off local shape needs no search.
- A rename of something that has reached data, config, and docs is a breaking change each time. Settle the word when the concept first appears.

## 2. One source of truth

Each fact, shape, and setting is defined in one place, and everything else derives from it or links to it.

A second copy drifts from the first, and a reader cannot tell which one is right.

- When two types, schemas, or functions declare the same fields or logic, extract the shared part under its own name. Do not extend a type made for another case to borrow its fields.
- When a shape is needed in two forms, such as a type and a validation schema, define one and derive the other.
- Stored data records facts. The views a screen needs are computed when read.
- A doc links to the config or code that owns a fact instead of restating it. Facts about how the system works today live in the README or architecture page that owns them, not in a plan or a design.

Stops where:

- Extract on shared meaning, not shared spelling. Two values that match today and change for different reasons stay separate.
- Facts over views applies when more than one view reads the data, or when its future queries are unknown. Data whose only reader needs exactly what the writer stores is stored plainly, and current state is a fact too. When it is unclear which holds, ask the user before shaping the data.
- A second copy can earn its place: a derived value whose query is too slow, or a doc that records the reason behind a choice. Mark it as derived, give it one owner that rebuilds it, and tie it to its source with a check where one is possible.
- An accepted design records what was decided then, so its body is never rewritten to match the code. A changed decision or a corrected fact is recorded the way the repo's design lifecycle says.

## 3. Small interface, deep module

Each new or changed module hides more than its interface costs callers to learn, its signature states the shapes it takes and returns, and code is split or merged by meaning.

Every interface is something each caller must learn. Many shallow pieces cost more to read than one deep one, and a signature that hides its shape pushes the guess onto every caller.

- Apply the deletion test to a new module: imagine deleting it. If its complexity vanishes, it was a pass-through, so remove it. If the complexity reappears across its callers, it earns its place.
- Prefer one general function with a parameter to an endpoint, command, or export shaped for one caller or one screen.
- Keep the rules of use inside the module. Callers should not have to call things in a set order or pass a flag that picks an internal mode.
- Give a named type to each shape that crosses a module boundary or recurs. Where callers know the shape, the signature says it instead of using the language's untyped escape hatch, and no caller casts a result to read it.
- Parse untrusted data against its shape where it enters.
- One function does one job, and a general helper lives in a file named for that job. Fold a file or an export with one importer, no test of its own, and no known second caller into its caller.

Stops where:

- Depth is measured at the interface, not in lines. A long function with a simple signature that reads well block by block stays whole, and a function that calls named steps in order does one job.
- Length alone never justifies a split, and matching a larger sibling never does. A file that has grown large is a reason to look for a split along meaning, such as one file per command.
- A piece with one caller keeps its own file when it is generic enough to publish, tested on its own, unrelated to its caller, on a runtime boundary, or required by its kind's template.
- An adapter that only translates is thin by design. So is a dispatcher, and so are several implementations of one interface.
- A one-off local value needs no named type. The untyped type is the honest one for data not yet parsed.

## 4. Generic core, real seams

A core names none of its consumers and takes what varies as arguments or config data. A seam is built for a second case that exists or is committed, and every other likely variation is recorded as an extension point.

A core that knows a consumer changes with every new consumer. A seam with one adapter is indirection whose shape is a guess from one case. A plan that lives in nobody's notes is invisible to the agent adding the second case, which then copies the first.

- Dependencies point at the core: adapters depend on it, the entry point depends on both, and the core depends on neither. The core holds no branch on a consumer's id and no consumer's word in a generic type.
- An adapter only translates. A decision a second adapter would have to repeat belongs in the core. A consumer's own policy, such as a prompt, a path, or a default, belongs with the consumer.
- What varies per install or costs money is config: plain typed data that states each setting with its type, description, and default where the owner can read them. One loader reads it at startup and passes each component its settings as arguments. Registration of which components exist is code and stays apart from the settings.
- Record a likely variation in the package README under "Extension points", with three lines: Today, Trigger, Change.
- Before you add a second case of anything, read the package's extension points and follow the entry. Extract the common part first; do not copy the first case or extend its type. Then delete the entry or rewrite it for the next trigger.

Stops where:

- A second case is real when it exists, sits on another branch, or the owner has committed to it. An extension-point entry alone does not make a seam due; its trigger does. A test stand-in counts only when testing through the real adapter is impractical.
- With no second case, the code stays inside its one consumer. Extract the core when the second case arrives.
- The first slice is thin but whole: one real adapter behind the seam, working end to end. When the next cases are known, do not cut it to the narrowest version.
- A value nobody changes stays a constant in code. A default is fine once it is declared with the setting, and a setting that spends money gets none.
- Record only variations that are likely, and delete an entry when its variation stops being likely.

## 5. No special cases

A new case goes through a mechanism the code already has, a normal state is an ordinary result, and each branch that remains reads as its condition and its outcome.

Each special case is a branch every reader must hold and every later change must respect. Rare branches run rarely, so they break unnoticed. A case expressed through an existing mechanism gets that mechanism's tests and display for free.

- Before you add a flag, a mode, or a guard that picks which code path runs, find the mechanism that already expresses the case, or redefine the normal case so that it absorbs it.
- A state callers treat as normal, such as a missing folder, an empty result, or a spent budget, is an ordinary result and not an error.
- When "nothing found" is a normal result, the function that produces it returns an empty value, defined once at the source.
- Lift preconditions to the top and return early, so the main path stays unindented. Name a compound condition for the yes-or-no question it answers.
- Give the fallback its own visible branch that says why. When several branches test one value, use the construct the language checks for completeness.

Stops where:

- A parameter that carries data the code treats the same way for every value, such as a filter, a limit, or a model, is no special case, even while one caller sets it. An option that states a real choice stays: as a parameter, or in config when it varies per install.
- Keep an error the caller must act on, and keep a skipped run visible.
- When no mechanism can express a case, a gate is fine, kept in the one place the mechanism offers.
- Do not force a different concept through an existing mechanism. It gets its own name (principle 1).
- A caller never writes a fallback over a missing value that means something failed (principle 6).
- Restructuring a branch changes no behavior. A new guard or default needs its own reason.

## 6. Finish the change

A fix removes the cause, a changed pattern reaches every instance, units of one kind keep one shape, and whatever is left appears in your final report.

A fix applied only where the symptom shows leaves the cause in place, and a change applied to one instance leaves two ways to do one thing. The next agent copies whichever it reads first. An unmentioned leftover costs most, because nobody knows to look for it.

- Before you change code for a bug, state the cause: "X causes this because Y." Fix where the bad value or event starts, then repeat the steps that showed the symptom and confirm it is gone.
- A third failed fix for one problem is a reason to stop and question the design.
- Scope is the problem, not the location. Every instance of the bug or pattern you are changing is in scope, wherever it lives. A different problem you notice on the way is out of scope: list it.
- A convention or a shape changes for every use in one change. When that outgrows the task, keep the old one and propose the change in your final report.
- Units of one kind, such as plugins, packages, or commands, share the same files, exports, and README sections in the same order. A new unit follows the kind's template and leaves out a part it does not need instead of stubbing it.
- Under a real constraint, take the shortcut and record it as debt where the next reader will find it: beside the code, in a task, or in your final report. A silenced check is a shortcut.
- End with a final report that lists the inconsistencies you left, the shortcuts you took, and any check you loosened.

Stops where:

- Things that look alike and mean different things are not inconsistent. Keep them apart.
- When the cause lies outside the system, such as a flaky network, handle it at the boundary with a retry, a timeout, or a clear error, and say why.
- A guard at a second layer is defense in depth once the source is fixed. Without the source fix, it is the hack.
- In an existing repo, follow the layout and names already in use.

## 7. Rules live in checks

A rule that a linter, a type, a test, a hook, or a permission can check is encoded there and run, and prose gives the reason and names the check.

Agents do not reliably follow instruction files. A check runs every time and fails the agent's own run, so the agent fixes its own output.

- When a new line of instructions states a mechanical rule, such as a banned command, an import direction, or a file location, build the check instead. Prefer the repo's existing linter, type checker, or test runner to a new script.
- A check runs in the repo's check command, a hook, or CI. A check that runs nowhere holds nothing.
- Once a check holds a rule, delete the restated rule from prose. Keep the reason, and name the check beside it.
- Tighten freely and loosen loudly. Lowering a threshold, turning a rule off, suppressing a finding, or skipping a test needs a reason beside it and a line in your final report.
- For a target the code fails today, record today's value and fail when it gets worse.

Stops where:

- Judgment stays in prose: whether a name says what the thing is, whether a concept does one job, whether a module is deep.
- A check is code to maintain. Keep slow checks out of the edit loop, or people switch them off.
- A check that ties two copies together is the fallback. Remove the second copy first (principle 2).
- A missing check you find during other work goes in your final report. Build it when building it is the task.

## When principles pull against each other

| Tension | What decides |
|---|---|
| Deep modules against one job per function | Meaning. Split where the pieces have different jobs and can be read apart; keep whole what must be read together. |
| A generic core against building only what is needed | A real second case. Until one exists or is committed, keep the code in its consumer and record the extension point. |
| One source of truth against keeping separate things separate | Whether the two change for the same reason. Shared spelling alone is not shared meaning. |
| Carrying a change everywhere against the size of the task | Whether it is the same problem. The same problem is fixed everywhere; a different one is listed. A convention too large to move in one change stays as it is. |
| No special cases against one meaning per concept | Whether the case is the same kind of thing. A different concept gets its own name instead of a slot in an existing mechanism. |
| Empty results against hidden failures | Where the value comes from. The producer returns an empty value for a normal "nothing"; a caller does not paper over a failure. |

## What to leave alone in a review

- Code the change neither adds nor alters. List a problem there only when it is the same problem the change fixes.
- Anything a check in the repo already enforces, and any choice the repo's standards file endorses.
- A long function or file that reads well.
- A parameter with one caller that carries data.
- A seam with one adapter whose second adapter is committed.
- State stored plainly because its only reader needs it as written.

State each finding as a judgment, with the principle it rests on and the smallest change that fixes it. When a "stops where" line might apply, say so instead of dropping the finding or asserting it.
