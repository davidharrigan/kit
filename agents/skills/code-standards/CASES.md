# Cases

Each case is one decision David, the author of these standards, made in one of his repos, with the situation that made it the right call there. Read a case to see how a principle in [SKILL.md](SKILL.md) is weighed. Do not lift a case into a rule: the same code in another situation may call for the opposite decision.

Most cases come from brain, whose system is called Tower: a core package, connectors that sync outside systems, jobs, and a dashboard. Others come from engram and tako. Each case names its commit, and the session a quote comes from where one is recorded.

## 1. One name, one meaning

### `item_events` became `events`

- **Situation:** Brain's store had a table named `item_events` that every connector wrote to, and a hook `events?(prev, next)` that turned one record's change into events. David: "item_events is not a great name - it means nothing." Of the hook: "prev/next are per item scoped? I forget what this means, what is implied?" (session 0ac36120)
- **Decision:** Commit 597cb47 named each table for what it holds and the hook for what it does: `events` for the append-only log, `subscriptions` for a followed thing and its position, and `transitions(prev, next, record)` for the hook.
- **Why here:** Even the repo's owner could not recall what the signature implied. A reader with only the name had no chance.

### `List` became `View` on every surface

- **Situation:** Brain renamed a core concept from List to View.
- **Decision:** Commit 191e7df changed 30 files in one change: the type and its exports, each package's file name, the config key, the API query parameter, the dashboard client, the READMEs, the glossary, and a scaffold template. Stored ids such as `github:my-prs` kept their values.
- **Why here:** A rename that stopped at the type would have left the old word in config, routes, and docs for the next agent to copy.

### A sync that never returned was a watch

- **Situation:** Brain followed Claude transcripts with a sync job scheduled every minute under the id `watch:claude:sessions`. David: "watch needs to be a separate thing - sync ingests data into Sources. Watch is more narrow." (session 4f06dc1c)
- **Decision:** Commit 4d7ebfe made it a watch: a file watcher plus a pass once a minute. The glossary defines Sync as a polled pass that returns when caught up and Watch as a pass that streams until stopped.
- **Why here:** One name was covering two behaviors, and the code's behavior contradicted the name it ran under.

### Four fields about when a job runs became `triggers`

- **Situation:** A brain `Job` had a `schedule`, a `watch` flag, a `when` predicate that skipped scheduled runs, and a `condition` string describing that predicate. David: "watch being on Job doesn't really make sense." (session d1defd88)
- **Decision:** Commit 0f99942 replaced them with one concept, `triggers`: a schedule, a list of event types, or `init`.
- **Why here:** Four fields described one thing, when a job runs, and one of them existed only to describe another in words.

### A new name could not fix a missing concept

- **Situation:** David asked of `interface Vocabulary { topics: Page[]; categories: Page[] }`: "I don't understand how this name makes sense just seeing the fields." The agent renamed it `Taxonomy` and kept the fields. (session 2778211e)
- **Decision:** David described the concept that was missing, an entry with a type, a parent, a name, and a description: "Instead what you did was mash everything into one thing." The code still declares `Vocabulary`.
- **Why here:** No honest name fit because the shape was wrong. The fix was to the model, and the rename only moved the problem.

### Agent messages borrowed A2A's shape

- **Situation:** Brain kept task conversations in a `task_comments` table and an agent's answer in two columns on the task. While designing agent messaging, David found his model was "very similar to what A2A is, so the structures can be borrowed from the spec", and questioned a separate thread concept against A2A's `contextId`. (session d1defd88)
- **Decision:** Commit 9c66f79 moved both into one `Message` with A2A's field names. The commit states its one deviation, `author` in place of `role`, and the type leaves out A2A's `extensions`.
- **Why here:** The concept was about to be stored and to enter the glossary, and a published protocol already covered it. In engram, commit 25c883d2 made the same move for tooling, replacing an in-house component harness with Storybook.

## 2. One source of truth

### The `workstream` column was removed

- **Situation:** The brain dashboard grouped activity into workstreams, and the proposed `events` table had a `workstream` column. David: "that's mainly a UI only concept. I don't want to design the data around what's being visualized." (session 0ac36120)
- **Decision:** The column was removed, and one query function derives the workstream when read. The same design replaced events typed only `created` or `changed` with named types that carry when they occurred, and replaced a cumulative usage blob with one event per turn, summed on read.
- **Why here:** David wanted the data to outlast the screen in front of him: "I want to correct data so that there's more flexibility in what can be visualized." Brain still stores current state plainly in `records`, beside the log.

### Job options were extracted instead of extended

- **Situation:** `WikiJobOptions` held `schedule`, `model`, and `maxBudgetUsd`. Two jobs extended it and a third took it whole, so that third job carried a schedule it never used.
- **Decision:** Commit 4d7ebfe split it into `AgentJob` (model and budget) and `ScheduledJob` (the schedule), and each job combines the ones it needs.
- **Why here:** The type's name fit only its first user, and the others borrowed its fields. The extraction is unfinished: another job type still restates both fields.

### As-built facts moved out of the plan

- **Situation:** Brain's `PLAN.md` held the architecture, the store tables, and the API routes beside build history and unbuilt work.
- **Decision:** Commit 4957cd3 moved each as-built fact into the README of the package that owns it, and `PLAN.md` kept only planned work.
- **Why here:** Engram showed the cost of the other way. Its accepted designs were edited in place, one carried seven post-acceptance entries, and one rename took an edit in five accepted designs.

### One schema defined the agent's output

- **Situation:** Brain's agent runner took a schema typed as an untyped record and returned `answer?: unknown`. A caller passed a hand-written JSON schema that repeated an interface field by field, then cast the result back. David: "why unknown? could it be generic?" (session 16271b21)
- **Decision:** Commit 8081afb made the runner generic over its output, and one schema now yields both the type and the JSON schema the agent sees.
- **Why here:** The shape lived in three places: the interface, the schema, and the cast. One leftover remains: the caller still writes a fallback over `output`, because the result type marks it optional even after the run has finished.

## 3. Small interface, deep module

### Ten endpoints became four read functions

- **Situation:** The proposed Tower API had ten endpoints, including one that returned four fixed numbers for one screen's tiles. David: "keep the API surface small, so that the underlying function is deeper and can be extended for other uses if needed later." (session 7568e18b)
- **Decision:** Commit fb1a592 put the logic in four read functions that the CLI and the server both call. One takes a filter and a cursor and hides the SQL behind it, and a new tile needs no new endpoint.
- **Why here:** Several endpoints were shaped for one screen. The general functions serve the server and the CLI alike.

### General helpers got their own files

- **Situation:** Two Markdown helpers sat in a connector's main file beside its sync code, and a new feature needed them. David: "don't put general obsidian / markdown helpers into specific files instead piling everything into single file for this change." (session 2778211e)
- **Decision:** Commit f2f9a8e gave each helper a file named for its job, with its own tests. One now has five importers.
- **Why here:** The helpers were general and a second user had arrived. In the same commit a package with one real user was folded into that user: "what about just merging wiki and vault?"

### The CLI split when its meaning showed a seam

- **Situation:** Moving a CLI to a command library, the agent offered one file or about ten, "several under 15 lines". David: "only split if it's going to be a huge file." (session 4675b6af)
- **Decision:** The CLI stayed one file until it reached 477 lines. David then asked for one file per top-level command, with each declaration beside the function it runs, and commit 7ad18e5 did that. One command kept its nine subcommands together.
- **Why here:** The split waited until the file was large, then followed the command tree instead of a line count. The per-command files also let each handler load its dependencies only when it runs.

## 4. Generic core, real seams

### The agent package was generic from the first adapter

- **Situation:** The plan was a connector for one agent host, herdr, that owned agent sessions, their status, and their actions. David wanted a package "that is not herdr specific", with herdr as "an 'implementation' or consumer", and named the second adapter up front: "I actually want both `herdr` and `hc` - but want to start with `herdr`." (session ffa1e0a4)
- **Decision:** Commit b461a71 built a provider interface in a generic package with herdr as its only adapter. Three days later commit 3fd7f65 added a second host as one new connector file and one line of registration, with no change to the generic package.
- **Why here:** The owner had committed to the second adapter, so the seam was real before the second adapter existed.

### Policy left in an adapter was moved out

- **Situation:** After that split, the herdr adapter still read Claude transcripts for token usage, so only sessions herdr could see were counted. David wanted to "make this more generic". (session 0ac36120)
- **Decision:** Commit 597cb47 deleted that file in favor of a connector that reads every session's transcript.
- **Why here:** Usage counted only the sessions one host could see. The calculation belonged to no single host.

### The config file read like code

- **Situation:** Brain's config file imported every connector and job factory, defined predicates, and merged a second file through a dynamic import. David: "it feels too much like reading code, and not config." (session 3fdb85c2)
- **Decision:** Commit 4d7ebfe split it into a registry file listing which connectors and job types exist, and a config file of plain typed data keyed by job id. Schedules became structured values that compile to cron and still accept a raw cron expression.
- **Why here:** The owner reads this file to learn what will run and what it will cost. Earlier, a model id held in a constant got the comment "This should go in the config", and every agent job now states its model and budget with no default.

### The first slice was thin but whole

- **Situation:** In tako, two plans for a first version came up for review.
- **Decision:** Of one: "github plus a connector seam is good enough to start." (session cac68c7d) Of another: "Why do I have to settle for the 'narrowest version'?" (session c1fc33aa)
- **Why here:** The two remarks bound a first slice from both sides. One real provider behind the seam is enough, and a cut narrower than the steps already known is too little.

## 5. No special cases

### Working hours moved into the schedule

- **Situation:** Two sync jobs ran every few minutes behind a `workingHours` predicate, with a `condition` label so the dashboard could describe the hidden rule. David: "conditional i think should be removed. weekday only can be expressed in crontab." (session 99e538cc)
- **Decision:** Commit d59fafe put the hours and weekdays in the schedule and deleted the predicate and the label.
- **Why here:** The schedule could already say it, and saying it there fixed a display bug for free: "each job's next run time is accurate." Four jobs kept a predicate, because no schedule can express "only when notes changed".

### Normal states stopped being errors

- **Situation:** Brain's file helper was asked for the Markdown files of a folder that may not exist, and its agent runner could reach its spend cap mid-run.
- **Decision:** The helper returns an empty list for a missing folder, and the runner returns `outOfBudget: true` instead of throwing.
- **Why here:** Callers treat both states as normal. A manual run of a job that is already running still fails with an error, because the person asked for a run that will not happen, and David asked that skipped runs "emit skipped event instead so that becomes visible".

### A nested conditional became one branch per case

- **Situation:** A sandbox decided tool permissions in one expression: a conditional inside a conditional, ending in a silent `false`. David: "What is going on here?", then "I see now, but this should be restructured. too confusing." (session c91aa85d)
- **Decision:** Commit aa8a81e gave each group of tools its own branch that denies with its own reason, named the page test, and made the fallback a visible branch that says the tool is not available.
- **Why here:** The author of the review had to work out what the expression did before he could judge it.

## 6. Finish the change

### A dark background hid a page reload

- **Situation:** Switching tabs on the Tower dashboard flashed white. The first fix set a dark background on the page. Panels still vanished on each switch. David: "What you did is a hack to not flash white." (session 4f06dc1c)
- **Decision:** Commit 3e1d7fe fixed the two causes: tab links reloaded the page, and each panel started from no data. Tabs now switch in place, and a panel starts from the last data its path returned.
- **Why here:** The symptom had a nameable cause that the first fix never touched. The dark background stayed as a first-paint default, no longer standing in for the fix.

### "Left alone" was the same bug

- **Situation:** An agent fixed one connector to write local dates, then reported: "Left alone: github and gdocs also write their `created` and `updated` frontmatter dates in UTC." David: "So now these are inconsistent? These should use local time too." (session 0e4911e8)
- **Decision:** Commit ffef008 exported one `localDay` function, deleted three private copies of it, pointed four connectors and a view at it, and added tests that pin the time zone.
- **Why here:** The siblings had the bug the agent had just fixed, so they were in scope. In another session David saw a label that read `claude` where every other place showed `claude:watch`, a different problem from the one in hand, and chose "can fix later". Because it was listed, he got to choose.

### Connectors got one shape

- **Situation:** David: "Each connector should be structured almost the same and have a README that follows some template." No connector had a README. (session 0e4911e8)
- **Decision:** Commit d071b01 added a scaffold skill that sets the source layout and a README template with fixed sections in a fixed order, with optional parts marked "Only when…". Commit cf990c1 gave each existing connector a README in those sections.
- **Why here:** Seven units of one kind existed with no shared layout written down. The source layout has not caught up: five connectors lack a file the template requires, and nothing checks the old ones.

### A deferred move was written down

- **Situation:** During other work, moving the agent runner into its own package came up. (session 2778211e)
- **Decision:** David deferred it and asked to save it as a memory "so it's not lost". Commit 8081afb made the move later.
- **Why here:** The move was put off, and writing it down where the next session would find it kept it from being dropped.

## 7. Rules live in checks

### Instructions became lint checks

- **Situation:** Engram's agent docs carried mechanical rules. David asked for an audit: "Claude is not a linter. Check where instructions can be replaced with linters, code formatters, or hooks." (session 0475f611)
- **Decision:** Commit 0434c9ad added a conventions script, run by the lint command and CI, and a lint rule banning one API. The PR template and three docs dropped the rules the checks now enforce.
- **Why here:** Each rule was mechanical: two things that must appear together, or a banned call.

Two related decisions are recorded without their discussion. Engram's coverage gate is a ratchet: since commit 266c7b21 a PR fails below a recorded baseline, and each push to main raises the baseline. In tako, David wanted blocked commands "done by permission setting" (session 39720198), and the repo's agent settings deny them.
