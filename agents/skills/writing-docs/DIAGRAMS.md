# Diagrams

Worked mermaid examples on engram subject matter, plus the type-selection table and drawing rules. Whether a diagram earns its place at all is judged in [SKILL.md](SKILL.md) §5; this file is the reference for which type to reach for, how to draw it, and its shape and syntax.

**One diagram carries one concept.** The reader who came for the FK topology should not have to filter out the call path; a diagram trying to show two things shows neither, so split it. **A diagram is not done until it renders** ([GitHub rendering](#github-rendering)) — a broken mermaid block is louder than a missing one but still lands on `main` if nobody looks, so preview it before you commit.

## Choosing a type

| Relationship                       | Type              | Example                                              |
| ---------------------------------- | ----------------- | ---------------------------------------------------- |
| dependency / call structure        | `graph TB`        | the system diagram in `docs/architecture/README.md`  |
| ordered exchange across a boundary | `sequenceDiagram` | `invoke` → Tauri command → `_impl` → DuckDB          |
| legal transitions of one entity    | `stateDiagram-v2` | the import store's `scanning` → `importing` → `done` |
| table topology and FK direction    | `erDiagram`       | `src-tauri/src/db/schema.sql`                        |

## Drawing rules

- **Cap at roughly 12 nodes,** splitting by subsystem past that — a diagram nobody can scan is worse than the paragraph it replaced.
- **Label every edge with a verb,** because an unlabelled arrow only means "related somehow".
- **Use `subgraph` only for a real boundary** — process, crate, storage tier. A box reads as a boundary whether you meant one or not, so never group things because they look tidy together.
- **Dashed edges only for optional or fallback paths,** and say which in the label.
- **Put the reader's entry point at the top,** so the eye starts where the story does.
- **Never encode meaning in colour alone** — it is lost to a colourblind reader and to a printed diff.

## `graph TB` — dependency and call structure

Use when the reader needs the shape of a call path: what fans out, what crosses a boundary, what is optional.

```mermaid
graph TB
    UI[ImportButton.tsx]

    subgraph rust["engram_lib (Rust)"]
        Cmd[commands::import_assets]
        Impl[import_assets_impl]
        Walk[asset::import]
        Exif[asset::exif]
        Thumb[asset::thumbnail]
        Video[asset::video]
    end

    FF[[ffmpeg / ffprobe sidecars]]
    DB[(engram.db)]

    UI -->|invoke import_assets| Cmd
    Cmd -->|spawn_blocking, hands it AppState| Impl
    Impl -->|walks folders, dedups by blake3| Walk
    Walk -->|per file, on rayon workers| Exif
    Walk -->|per file, on rayon workers| Thumb
    Walk -->|per video| Video
    Thumb -.->|optional: ffmpeg::command| FF
    Video -.->|optional: ffmpeg::command| FF
    Walk -->|INSERT assets, asset_exif| DB
```

One entry point at the top, one real boundary, the per-file work fanning out from `asset::import`, and the two edges that can fail without failing the import drawn dashed.

Import fans out across rayon workers, so nothing downstream may assume event or row ordering; a missing sidecar costs thumbnails and video metadata, never the import itself (`docs/architecture/README.md#ffmpeg`).

## `sequenceDiagram` — an ordered exchange across a boundary

Use when the order of messages is the content, and at least three parties take part.

```mermaid
sequenceDiagram
    participant UI as ImportButton.tsx
    participant Cmd as commands::import_assets
    participant Impl as import_assets_impl
    participant DB as DuckDB engram.db

    UI->>Cmd: invoke("import_assets", { paths })
    Cmd->>Impl: spawn_blocking, passes &AppState
    Impl->>DB: INSERT assets, asset_exif
    Impl--)UI: emit("import:progress", Discovered / Imported / Skipped / Errored)
    Impl-->>Cmd: ImportResult
    Cmd-->>UI: ImportResult, or an error String
```

Solid arrows for calls, dotted `-->>` for returns, and the open `--)` for the fire-and-forget event that arrives out of band with the response.

Only the top arrow crosses the Tauri IPC boundary — everything below it is plain Rust over `&AppState`, which is why integration tests drive `_impl` directly with no running app (`docs/testing.md`, the `<command>` / `<command>_impl` convention).

## `stateDiagram-v2` — legal transitions of one entity

Use when the question is "what can happen next", not "what calls what".

```mermaid
stateDiagram-v2
    [*] --> idle
    idle --> scanning: startImport()
    scanning --> importing: setDiscovered(total)
    importing --> importing: addImported / addSkipped / addErrored
    importing --> done: imported + skipped + errored reaches total
    done --> idle: reset()
    note right of done
        derived from events, not stored
    end note
```

Four states of one store (`src/lib/stores/import.ts`), each edge labelled with the exported function that causes it, and the one derived state called out.

`done` is computed from progress events, so it can flip before the last row is committed and queryable — code that reads the database after an import waits on `finishImport()`'s `finishedCount` instead.

## `erDiagram` — table topology and FK direction

Use when the reader needs to know which table points at which, and with what cardinality.

```mermaid
erDiagram
    projects |o--o{ timeline_tracks : "project_id, nullable"
    timeline_tracks |o--o{ timeline_clips : "track_id, top-level clips"
    timeline_clips |o--o{ timeline_clips : "parent_id, child clips"
    assets ||--o| asset_exif : "id is both PK and FK"
    assets |o--o| assets : "live_pair_id, Live Photo pairing"
```

FK direction and cardinality only — no columns, because the column list belongs in `schema.sql`, which cannot drift from itself. Read the left marks: every nullable FK is `|o` (zero or one), and only the `asset_exif` row earns a `||`, on the `assets` end, because its `id` is `PRIMARY KEY REFERENCES assets(id)` and so can never be null.

A clip hangs off a track or off another clip and never both — `CHECK ((track_id IS NOT NULL) != (parent_id IS NOT NULL))` in `src-tauri/src/db/schema.sql` — and that self-FK is why a cascade delete peels the subtree children-first in autocommit (`docs/decisions/0008-timeline-cascade-deletes-run-in-autocommit.md`).

## Bad vs. good, same subject

Both diagrams claim to explain the same thing: how an import gets from the button to the database.

### Bad

```mermaid
graph LR
    subgraph Frontend
        A[UI]
        B[Stores]
        C[api.ts]
    end
    subgraph Backend
        D[main.rs]
        E[lib.rs]
        F[commands.rs]
        G[state.rs]
        H[asset]
        I[db]
        J[timeline]
        K[ffmpeg.rs]
    end
    subgraph Data
        L[(DuckDB)]
        M[Files]
    end
    A --> B
    B --> C
    C --> F
    D --> E
    E --> F
    E --> G
    F --> H
    F --> J
    H --> I
    H --> K
    I --> L
    H --> M
    J --> I
```

It looks like architecture and teaches nothing:

- **Thirteen unlabelled edges.** `E --> G` could mean "constructs", "reads from", "is in the same crate as", or "imports the type". The reader picks one and is wrong about half the time.
- **The one boundary that matters is invisible.** `C --> F` is the IPC hop — the only edge on the page that changes how you write code, being serialised, async, and `String`-erroring — and it is drawn exactly like `H --> I`.
- **The subgraphs are decorative.** `Frontend` / `Backend` / `Data` restate what the node names already say. A box promises a boundary; these deliver a colour.
- **It answers a question nobody asked.** `main.rs`, `lib.rs`, and `timeline` are not on the import path, and the module inventory already exists as a tree in `docs/architecture/README.md` — so this duplicates that tree and will drift from it.
- **No entry point.** Left-to-right with four sources, so the eye has nowhere to start.

### Good

```mermaid
graph TB
    UI[ImportButton.tsx]

    subgraph ipc["Tauri IPC — serialised, async, errors become String"]
        Cmd[commands::import_assets]
    end

    Impl[import_assets_impl]
    Walk[asset::import]
    DB[(engram.db)]
    FF[[ffmpeg sidecars]]

    UI -->|invoke import_assets| Cmd
    Cmd -->|spawn_blocking, hands it AppState| Impl
    Impl -->|walks folders, dedups by blake3| Walk
    Walk -->|INSERT assets, asset_exif| DB
    Walk -.->|optional: thumbnails, video metadata| FF
```

Six nodes on one path, every edge labelled with what it does, and the only `subgraph` marking the only boundary that constrains the code.

What the edits bought: the import path is traceable end to end without guessing, the IPC hop is visibly different from a function call, and the dashed edge says a missing sidecar degrades the result instead of failing it. Everything cut was either wiring or already documented elsewhere.

## GitHub rendering

GitHub renders `mermaid`-tagged fences in Markdown, and a fence that fails to parse renders as a visible error box rather than disappearing — a broken diagram is loud, but it still lands on `main` if nobody looks.

What this repo already proves renders: `docs/architecture/README.md`'s system diagram uses `graph TB`, quoted `subgraph` labels, `<br/>` inside node labels, the `[(cylinder)]` shape, and a dashed `-.->` edge. Copy from there when unsure.

Do not rely on `click` handlers, custom themes, or anything needing page JavaScript — the render is sandboxed. Mermaid versions differ between a local editor and GitHub, so check the diagram in the PR preview instead of trusting a local render.

