# Issue tracker: local markdown in `docs/plans/`

Otto's work items are markdown files in this repo, set up the way Stonefold's are (Brandon, 2026-12-17). GitHub holds a
copy of the code only, public since 2026-12-18, so these files can be read by anyone: no GitHub Issues, no `.scratch/`
folder.

## A feature's folder

```
docs/plans/<YYYY-MM-DD>-<feature>/
├── spec.md
└── items/
    ├── 01-<slug>.md
    └── 02-<slug>.md
```

- The date is the day the spec is written. `<feature>` is a short slug in small letters.
- `spec.md` is what `to-spec` writes. Each work item is one file in `items/`, numbered in the order they are built.
  What `to-tickets` calls a ticket or an issue is a work item here.
- A small change (one chat, Brandon's "Yes, build it") needs no folder.

## When a spec counts as approved

Only when a line near its top says so, with Brandon's own words and the day:

```
Status: approved 2026-12-17: "Yes, build it"
```

Until then it says `Status: draft`. Only Brandon approves, in his own typed words. No item of a draft spec is built.

## A work item's lines

```
Status: ready-for-agent
Blocked by: 01, 02          (or "None")
```

The words are in `triage-labels.md`. Notes go at the foot, under `## Comments`.

## When a skill says "publish to the issue tracker"

Write the file in the feature's folder: the spec as `spec.md` with `Status: draft`, each item as `items/NN-<slug>.md`.
`to-spec`'s "apply the `ready-for-agent` label" means the items the spec leads to, not the spec.

## When a skill says "fetch the relevant ticket"

Read the file at the path given. Brandon may say just a number ("item 3").

## Building the items

- One builder chat works the items in order, the first open and unblocked one each time. An item is unblocked when every
  item it lists is `built` or `done`.
- Set `Status: claimed` before starting, then `Status: built <date>, <commit>` when it lands. Commit after each item.
- `done` means it was used on screen as a person would, or Brandon said it works. Say which under `## Comments`.

## Wayfinding

- **Map**: `docs/plans/<YYYY-MM-DD>-<effort>/map.md`. **Child item**: `items/NN-<slug>.md` in the same folder, with a
  `Type:` line (`research`, `prototype`, `grilling`, `task`) and a `Status:` line (`claimed`, `resolved`).
- **Next up**: the lowest-numbered item that is open, unclaimed, and not blocked by an unresolved one.
- **Resolve**: add the answer under `## Answer`, set `Status: resolved`, and add a line with a link to the map.
