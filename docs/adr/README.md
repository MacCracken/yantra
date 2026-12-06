# Architecture Decision Records

Decisions about yantra — what we chose, the context, and the consequences we accept. Use these when a future reader would reasonably ask *"why did we do it this way?"*

## Conventions

- **Filename**: `NNNN-kebab-case-title.md`, zero-padded to four digits. Never renumber.
- **One decision per ADR.** If a decision supersedes a prior one, add a new ADR and set the old one's status to `Superseded by NNNN`.
- **Status lifecycle**: `Proposed` → `Accepted` → (optionally) `Superseded` or `Deprecated`.
- Use [`template.md`](template.md) as the starting point.

## ADR vs. architecture note vs. guide

| Kind | Lives in | Answers |
|---|---|---|
| ADR | `docs/adr/` | *Why did we choose X over Y?* |
| Architecture note | `docs/architecture/` | *What non-obvious constraint is true about the code?* |
| Guide | `docs/guides/` | *How do I do X?* |

## Index

- [0001 — yantra is a library, not a framework](0001-yantra-is-a-library-not-a-framework.md) — `cyrius test` stays the runner; yantra adds the verbs `.tcyr` files use to drive browsers and mobile devices.
- [0002 — public API frozen at 0.9.0 for 1.0.0](0002-public-api-frozen-at-0.9.0-for-1.0.0.md) — the 46 public `yantra_*` verbs are the 1.0.0 surface; frozen at 0.9.0, additive-only from 1.0.0 on.
- [0003 — auto-wait means actionability, and the element-state verbs](0003-auto-wait-means-actionability.md) — click / tap / type wait for visible, stable, enabled and hittable (5 s deadline, `YANTRA_ERR_NOT_ACTIONABLE`); `yantra_text` / `_attr` / `_is_visible` / `_is_enabled` added (46 → 50).
- [0004 — verbs dispatch through a `Transport` trait](0004-transport-trait.md) — each session holds a `dyn Transport`; CDP and WebDriver are impls in `src/protocol/transport.cyr` until cyrius's lint accepts a cross-module impl.
