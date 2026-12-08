# Domain Docs

How the engineering skills should consume this repo's domain documentation when exploring the codebase.

This is a single-context repo: use the root `GLOSSARY.md` as the shared glossary and `docs/adr/` for architecture decisions.

## Before exploring, read these

- **`GLOSSARY.md`** at the repo root: read the shared domain vocabulary before exploring the codebase.
- **[docs/03.业务域领域文档.md](../03.业务域领域文档.md)**: read before exploring domain behavior or creating or updating domain docs. Follow its authoring rules and index to the relevant domain documents.
- **`docs/adr/`**: read ADRs that touch the area you're about to work in.

If any of these files don't exist, **proceed silently**. Don't flag their absence; don't suggest creating them upfront. The `/domain-modeling` skill (reached via `/grill-with-docs` and `/improve-codebase-architecture`) creates glossary and ADR files lazily when terms or decisions actually get resolved.

## File structure

```text
/
├── GLOSSARY.md
└── docs/
    ├── 03.业务域领域文档.md
    ├── adr/
    └── domains/
```

Use the domain documentation index for the current list of business domains.

## Use the glossary's vocabulary

When output names a domain concept in an issue title, refactor proposal, hypothesis, test name, or implementation note, use the terms defined in `GLOSSARY.md`. Do not drift to synonyms the glossary explicitly avoids.

If the concept you need is not in the glossary yet, reconsider whether it belongs to the project's domain language. Note a real gap for `/domain-modeling`.

## Flag ADR conflicts

If output contradicts an existing ADR or architecture decision doc, surface it explicitly rather than silently overriding it.
