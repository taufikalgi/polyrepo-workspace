# Workspace conventions

These rules are the default development process for every repository in the workspace. They cover issues, branches, commits, pull requests, review, quality gates, releases, cross-repository changes, and agent skills.

A project repository owns its stack, commands, and deployment details. This file owns the process that projects share. When a project needs a different rule, its `AGENTS.md` records the deviation and the reason. Without a recorded deviation, these rules apply.

Projects link to this file. They do not copy it. A project `AGENTS.md` points to `../readme/CONVENTIONS.md`, or to the guide's path in that workspace, and lists only the project's own rules. A copied convention drifts from this file and stops being a standard. By default, projects follow the current `main`. A project that needs a stable process names a tag in its `AGENTS.md`.

## Project baseline

Every project repository has these files. If one does not apply, `AGENTS.md` says why. The `impldocs/` standard is required for every project and has no opt-out.

| Item | Purpose |
|---|---|
| `README.md` | What the project does, how to run it, and where the deeper docs live. |
| `AGENTS.md` | Stack, commands, local skills, risky paths, and deviations from this file. |
| `impldocs/README.md` | Implementation notes and plans index. Required for every project. |
| `.env.example` | Configuration names with fake values. Never real secrets. |
| CI workflow | The required checks for every pull request. |
| Deployment docs | Required when the project deploys. Link the shared runbook. |

Settings on the repository host:

- Protect `main` from direct pushes.
- Require a pull request and at least one approval.
- Require the project's CI checks.
- Require linear history and squash merges.
- Block force-push and branch deletion.
- Turn on secret scanning, dependency alerts, and security advisories when the host offers them.
- Add `CODEOWNERS` for paths that need a named reviewer.

A solo project can merge without approval. It still opens a pull request and waits for CI.

To adopt the standard in an existing project, say "set me up" in the workspace. The agent links this file from the project `AGENTS.md`, adds the fields the repository documents, checks the baseline, and reports host settings that need your action. If you work without an agent, add the missing files, protect `main`, and record any rule the project cannot follow in `AGENTS.md`.

## Setup tooling

The workspace guide provides optional setup scripts and a doctor. The setup scripts list and clone repositories and report the project baseline. The doctor checks the guide, tools, screenshot helper, and every project, prints OK, MISSING, OUTDATED, or WARN, and gives a fix. The doctor is read-only.

Scripts stay workspace-level and stack-agnostic. They must work on Linux, macOS, and Windows PowerShell. Keep the shell and PowerShell behavior in sync. Project setup stays in the project repository.

## Session start

At the start of every new session, update the guide and every project repository before other work.

- Fetch remotes for the guide and every project repository.
- If a repository is on `main` and its worktree is clean, fast-forward with `git pull --ff-only`.
- Leave dirty worktrees, other branches, and diverged branches unchanged. Report them with the reason.
- Run the doctor from the guide with `--fetch` (`-Fetch` in PowerShell) and report every MISSING or OUTDATED result.
- Never discard local work, force-push, or merge branches to make a repository clean.

## Issues

- Open an issue before non-trivial work. A typo, a dependency bump, or a one-line fix can skip the issue.
- State the problem, the expected behavior, the acceptance criteria, and what is out of scope.
- One issue describes one outcome. Split unrelated work into separate issues.
- Link the pull request to its issue. Use `Closes #<number>` when the merge completes the work.
- For a change that crosses repositories, the owning repository holds the contract and the rollout order. Each affected repository gets its own issue and pull request.

## Branches

- `main` is the integration branch and stays releasable.
- Branch from the current `main` for each change.
- Name the branch `<type>/<short-slug>`, with the same types as commits. An example is `fix/session-expiry`.
- Keep branches short-lived. Rebase on `main` instead of merging `main` into the branch.
- Never force-push `main`. Force-push a feature branch only before review starts or when the reviewer agrees.
- Delete the branch after merge.
- Avoid long-lived `develop` or environment branches. When a project needs staged releases, tag the commit and promote the same artifact.
- To patch an old release, branch from the release tag as `hotfix/<version>-<slug>`. Merge the fix back to `main`.

## Commits

Use Conventional Commits 1.0.0 with a single-line message.

```text
<type>(<scope>): <short task description>
```

For example:

```text
fix(auth): redirect on expired session
```

- `type` is `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, or `revert`.
- `scope` is optional. Name the area, such as `auth` or `api`.
- Write the subject in the imperative mood, lowercase, and without a trailing period. Keep the full message under 72 characters.
- Do not add a body or footer. Put details, context, and breaking changes in the issue or pull request description.
- A breaking change adds `!` after the type or scope. State what breaks and how to migrate in the issue or pull request description.
- One commit carries one logical change. Do not mix formatting, refactoring, and behavior.
- The squash commit on `main` uses the pull request title, so the title must be a valid commit subject in the same format.
- Do not rewrite history that other people have based work on.

## Pull requests

- Every change to `main` goes through a pull request, including docs.
- Keep one concern per pull request. Split a refactor from a behavior change. Ship a large change as a stack of small pull requests.
- Keep each pull request small enough for one review. Split a large change into a stack of pull requests. When one pull request must be larger, explain why in the description.
- Open a draft only for early feedback. Mark it ready when CI passes and you have reviewed your own diff.
- The description answers why the change exists, what changed, what is out of scope, how you verified it, and what can break. Use the project template, or these headings: `Why`, `What changed`, `Scope`, `Verification`, `Blast Radius`.
- Include evidence from the [Evidence](#evidence) section for a user-facing, API, or CLI change.
- Link the issue.
- At least one approval is required. The author merges. Do not approve your own pull request.
- Reviewers check behavior, tests, security, data safety, and rollback. Leave formatting to the formatter.
- Resolve every review thread before merge. If you disagree, say why and ask the reviewer to resolve it.
- Address review with new commits. Do not force-push while review is open unless the reviewer agrees.
- Review within one working day, or say when you can.
- Merge with squash. Delete the branch. Keep `main` linear.

## Evidence

- A user-facing change includes a screenshot or recording in the pull request.
- An API or CLI change includes the command or request and its output.
- Evidence shows the changed behavior, not only that the service started.
- Store evidence where the project documents it. Prefer a CI artifact or a hosted link over a committed binary.
- If the project has no evidence workflow, leave the file in place and tell the user how to attach it to the pull request.
- When no evidence surface exists, say so in the pull request.
- The project owns its capture tool. If it has none, use the workspace `npm run screenshot` command or the browser tool in the agent harness. If none works, report the gap and propose the tool in the project repository. Keep project-specific capture dependencies in the project.

## Quality gates

A change is done when all of these are true:

- It meets the acceptance criteria in its issue.
- Tests cover the new behavior. A bug fix includes a test that failed before the fix.
- CI passes on the final commit.
- You verified the change on the surface users touch, not only by compiling. Name the command, request, or flow and its result in the pull request.
- The diff has no secrets, credentials, customer data, debug output, or commented-out code.
- Docs change with behavior, configuration, commands, or contracts.
- Non-trivial changes add or update an `impldocs/<slug>.md` note and its index entry in the same pull request.
- A database migration works with the previous release and has a rollback path. Use expand and contract.
- New critical paths have logs, metrics, or alerts.
- Dependency changes pass the security and license checks the project has.
- The deployment runbook changes when the deploy steps change.

## Implementation notes and plans

- Every project keeps implementation notes and future plans in `impldocs/` at the repository root following [`IMPLEMENTATION_NOTES.md`](./IMPLEMENTATION_NOTES.md). This standard is part of the project baseline.
- Use a note for non-trivial work that has a decision worth keeping or more than one step. Skip it for a typo, a small fix, or a routine dependency bump.
- Keep one note per initiative with status `planned`, `in progress`, `done`, or `dropped`. Start it as a plan and finish it as the implementation record.
- Link the issue and pull request. Track priority and ownership in issues, not in the note.
- Update the note and the `impldocs/README.md` index in the same pull request as the change. A `done` note has no open checklist items.
- Link `impldocs/README.md` from the project `README.md` and link `../readme/IMPLEMENTATION_NOTES.md` from the project `AGENTS.md`. State in the project `AGENTS.md` that non-trivial changes update their note in the same branch and pull request.
- The note lives in Git with the code. Local and remote agents read the same project files, not chat history or personal agent memory.

## Releases

- Tag released artifacts with SemVer, `v<major>.<minor>.<patch>`.
- Tag the verified commit on `main`. Never move or reuse a tag.
- Tag every release even when the project deploys on every merge, so rollback has a name.
- Release notes state user-visible changes, breaking changes, migration steps, rollback steps, and the artifact digest for deployed services.
- Build the artifact once and promote the same digest through environments. See [`DEPLOYMENT.md`](./DEPLOYMENT.md).
- A hotfix branches from the release tag, merges to `main`, and gets a new patch tag.
- Add a changelog when the project has external consumers. Generate it from commit history or maintain it by hand.

## Cross-repository changes

- The owning repository defines the contract, the rollout order, and the compatibility window.
- Change the owner first. Update dependents after the owner's change is available.
- Keep both sides compatible during rollout. Add the new shape, migrate consumers, then remove the old shape.
- Use one pull request per repository. Link them and state the merge order in each description.
- Do not merge a dependent change before the owner can serve it.
- Use a feature flag when a coordinated release is not possible.
- Keep the contract in the owning repository. Link to it from this guide instead of restating it.

## Agent and skill standard

- Start non-trivial work with the pstack mode described in [`README.md`](./README.md). Use normal chat for small or mechanical edits.
- Each project `AGENTS.md` states:
  - the path to this file and every deviation from it;
  - the stack and supported versions;
  - the install, run, test, lint, typecheck, build, and deploy commands, with the directory to run each from;
  - the local skills and their paths;
  - the verification the project expects, such as test commands, health checks, or screenshots;
  - risky paths, data, and operations;
  - the link to `../readme/IMPLEMENTATION_NOTES.md` and the rule that non-trivial changes update their `impldocs/` note in the same branch and pull request.
- If a command or step is missing, the agent stops and asks. It does not invent one.
- Project-specific skills live in the project repository and version with it. This repository holds the shared process and the pstack install guidance only.
- A skill states when to use it, the steps, the verification, and the failure modes. Keep secrets, credentials, and customer data out of skills.
- Do not commit personal harness settings, model choices, or credentials.
- An agent reviews its own diff against this file before it opens a pull request and reports what it verified.

## Changing this standard

- Open a pull request in this repository. The same branch, commit, and review rules apply.
- A wording fix gets a patch tag. A new rule or required file gets a minor tag. A rule that breaks existing project practice gets a major tag and an issue before the pull request.
- Update `README.md` and `AGENTS.md` in the same pull request when the file set or the rules change.
- Update the setup and doctor scripts when a baseline item or audit field changes.
- Keep this file project-agnostic. Do not add repository names, stack names, ports, service names, secrets, or local paths.
- Announce a breaking convention change to every developer before it merges.
