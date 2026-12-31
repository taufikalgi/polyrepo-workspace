# Implementation notes and plans

A required standard for every project repository to record implementation decisions and future plans in `impldocs/`. This guide owns the standard. Projects follow this file from the workspace guide instead of copying the rules, and they copy the templates.

## When to use it

Use an `impldocs/` note for work that has a decision worth keeping or more than one step:

- a new feature or a change to a service boundary;
- a migration or data model change;
- a cross-repository contract change;
- a refactor that changes structure.

Skip it for a typo, a small fix, or a routine dependency bump. The issue and pull request cover those.

Keep user documentation in `README.md` and the project docs. A note records why and how the work was done, not how to use the result.

A note is not a priority list. Track priority, ownership, and scheduling in issues or a project board, and link them from the note.

## Layout

```text
impldocs/
├── README.md      # index with status and links
└── <slug>.md      # one note per initiative
```

Use a short kebab-case slug for each note. Keep one note per initiative, not one per commit or pull request. The note is the future plan and the implementation record for that initiative. Start it as a plan, record decisions while the work runs, and finish it as the implementation record. `impldocs/README.md` lists every note with its status and issue link. It is the overview, not a ranked roadmap. Do not create a second note for the same work.

## Placement

Keep one `impldocs/` directory at the repository root. The workspace folder has no `impldocs/`; each project repository keeps its own. Do not add a separate `impldocs/` to each module or next to the code.

A note often covers changes across several modules, and one index keeps every plan visible. Module reference docs stay next to the code. Implementation notes and plans stay in the root `impldocs/`.

If the index grows, group notes under `impldocs/<area>/<slug>.md` and keep `impldocs/README.md` at the root as the only index.

Cross-repository work keeps the note in the repository that owns the contract. Dependent repositories link to that note from their own notes.

## Status

Each note has one status in its header:

| Status | Meaning |
|---|---|
| `planned` | The outcome and plan are written. Work has not started. |
| `in progress` | Implementation is underway. |
| `done` | The work merged and the implementation notes are complete. |
| `dropped` | The plan is no longer active. Keep the note with the reason. |

## Rules

- Write the note before or during the work. Update it in the same pull request as the change.
- Keep it short. Link the issue and pull request instead of repeating them.
- Record decisions and tradeoffs, not a log of every commit. The diff and tests show what changed.
- State what was verified and how. Include the command, request, or flow and its result.
- Move remaining work to issues and link them under Follow-ups. A `done` note has no open checklist items.
- Update the status when work changes. Mark a note `dropped` with the reason instead of leaving a stale plan.
- Keep secrets, credentials, and customer data out of notes.
- Link `impldocs/README.md` from the project `README.md` in the section that lists deeper docs. Link `../readme/IMPLEMENTATION_NOTES.md` from the project `AGENTS.md`, and state there that non-trivial changes update their note in the same branch and pull request.

## Harness independence

- These instructions live in Git with the code. Any agent, local or remote, follows the same project `AGENTS.md` and workspace guide files.
- Write the note to the branch and pull request that carries the change. Do not keep the only copy in chat history, agent memory, or a personal workspace file.
- Pull the latest default branch before work. When two agents work at the same time, use separate branches and pull requests.

## Note template

Copy this template into `impldocs/<slug>.md`. `Plan` holds the future steps before and during work. `Follow-ups` holds remaining work after the change lands.

```markdown
# <Title>

Status: planned
Last updated: YYYY-MM-DD
Issue: #<issue>
Pull request: #<pr>

## Why

<The problem and the outcome this work produces.>

## Scope

<What is in and what is out.>

## Plan

- [ ] <Step or milestone.>

## Decisions

<Choices that are hard to reverse and why. Include alternatives that were rejected.>

## Implementation

<What was built, where it lives, and how the pieces fit. Fill this in as work lands.>

## Verification

<What was checked, on which flow or interface, and the result.>

## Follow-ups

<Open work and next steps. Link issues. Leave empty when the note is done.>
```

## Index template

Copy this template into `impldocs/README.md`:

```markdown
# Implementation notes

Index of implementation notes and plans for this repository. Start new notes from the template in the workspace guide's `IMPLEMENTATION_NOTES.md`.

| Note | Status | Issue |
|---|---|---|
| [<Title>](<slug>.md) | planned | #<issue> |
```
