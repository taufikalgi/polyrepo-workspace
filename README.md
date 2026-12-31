# Development Workspace

A project-agnostic workspace for multiple independent Git repositories.

The workspace is a plain folder, not a Git repository. The workspace guide lives in its own Git repository, cloned into that folder as `readme`. Each project is cloned next to it and keeps its own repository, docs, and commands.

## Table of contents

- [Workspace layout](#workspace-layout)
- [Create a workspace](#create-a-workspace)
- [Setup scripts](#setup-scripts)
  - [Check your setup](#check-your-setup)
- [Magic word: “set me up”](#magic-word-set-me-up)
- [Session start](#session-start)
- [Agent standard](#agent-standard)
  - [Using pstack](#using-pstack)
- [Workspace conventions](#workspace-conventions)
- [Implementation notes and plans](#implementation-notes-and-plans)
- [Repository files](#repository-files)
- [Adding repositories](#adding-repositories)
- [Running and developing](#running-and-developing)
- [Future development](#future-development)
  - [Daily loop](#daily-loop)
  - [Cross-repository changes](#cross-repository-changes)
  - [Adding or removing a repository](#adding-or-removing-a-repository)
  - [Updating dependencies](#updating-dependencies)
  - [Reusing this workspace](#reusing-this-workspace)
- [Deployment](#deployment)
  - [Deployment runbook](./DEPLOYMENT.md)
- [Rules](#rules)
- [Troubleshooting](#troubleshooting)
- [License](#license)

## Workspace layout

```text
<workspace>/
├── readme/           # this repository: workspace guide and shared runbook
├── <project-a>/      # independent Git repository
└── <project-b>/      # independent Git repository
```

| Path | Git repository | Purpose |
|---|---|---|
| `<workspace>/` | No | Plain folder that only groups the repositories. Never run `git init` here. |
| `<workspace>/readme/` | Yes | This guide, agent instructions, shared conventions, setup tools, license, and shared deployment runbook. |
| `<workspace>/<project>/` | Yes | A project repository with its own docs, stack, and commands. |

## Create a workspace

Create a folder for the workspace, then clone this repository into it as `readme`:

```bash
mkdir <workspace>
cd <workspace>
git clone <workspace-repository-url> readme
```

Clone each project repository next to `readme`:

```bash
git clone <project-repository-url>
```

The workspace folder is not a repository. Only `readme/` and the project repositories have Git history.

Start your coding agent from the workspace folder. If it does not load nested instruction files, point it at `readme/AGENTS.md`.

If a repository is private, authenticate with its host first.

## Setup scripts

Two optional scripts handle repository discovery, cloning, and the baseline audit from a terminal. They do not replace the [magic word](#magic-word-set-me-up) checklist.

Linux and macOS:

```bash
cd readme
./setup.sh
```

Windows PowerShell:

```powershell
cd readme
.\setup.ps1
```

Both scripts:

- list the project repositories beside `readme/`;
- ask for repository URLs and clone new ones beside `readme/`;
- print an audit of each repository;
- report missing tools.

The scripts do not run project setup commands and do not edit project files. The agent still reads each project's docs and follows the magic word checklist.

Pass repository URLs to skip the prompt:

```bash
./setup.sh <repository-url> [<repository-url> ...]
```

```powershell
.\setup.ps1 <repository-url> [<repository-url> ...]
```

Add `--with-screenshot` (`-WithScreenshot` in PowerShell) to install the optional screenshot helper. It needs Node 20 or later and npm, and downloads Chromium. If you install the helper separately, run `npm ci` and `npx playwright install chromium` in `readme/` first.

Capture a screenshot:

```bash
npm run screenshot -- <url> <output.png>
```

The script writes the file and prints its path. Use the project's own capture command when it has one.

### Check your setup

Run the doctor from `readme/`:

```bash
./doctor.sh
```

```powershell
.\doctor.ps1
```

The doctor checks the guide, tools, screenshot helper, and every project. It prints each check as `[OK]`, `[MISSING]`, `[OUTDATED]`, or `[WARN]`, with a fix for anything that is not OK. It does not change the working tree. It exits 1 when a required check fails, so it can run in CI.

Add `--fetch` (`-Fetch`) to refresh remote-tracking branches before the outdated check. Otherwise the doctor uses the last fetch.

Optional checks, such as the screenshot helper, do not fail the command. Manual checks for host settings and pstack are listed at the end.

## Magic word: “set me up”

Say **“set me up”** to your coding agent. It works from the workspace folder or from inside `readme/`.

This is the instruction it must follow, not a script:

1. Treat `readme/` as the workspace guide repository, not a project. If the current directory is `readme/` or inside it, use the directory that contains `readme/` as the workspace folder.
2. List the top-level directories in the workspace folder, ignoring hidden entries. Treat a directory as a project repository only if it has its own Git history or project docs. Ask you which repositories to set up. Accept one repository, a list, or a mix of existing directories and new repository URLs. Include an "all existing" option. If you already named repositories, use that list. Clone new repositories beside `readme/`, never inside it. Do not invent repository names or URLs.
3. For each selected repository, read its `README.md`, `AGENTS.md`, and any setup documentation.
4. Follow that repository's own setup requirements in the order its docs specify. Do not assume a language, framework, package manager, service, port, or command that the repository does not document.
5. Capture evidence after setup. For a UI, take a screenshot of the running app using the project's capture command, the workspace `npm run screenshot` command, or the browser tool in the agent harness. For an API or CLI, capture the command or request and its output. Follow the Evidence section in `CONVENTIONS.md`. Save the evidence outside `readme/` and outside the project's tracked files unless the project documents an evidence path. Include the path or link in the report.
6. Integrate the workspace standard from `CONVENTIONS.md` in each project:
   - Link the workspace guide's `CONVENTIONS.md` from the project's `AGENTS.md` (normally `../readme/CONVENTIONS.md`). Add missing fields without replacing the project's existing rules.
   - Add the fields that `CONVENTIONS.md` requires, using only facts the repository documents.
   - Adopt the implementation notes standard. Create `impldocs/README.md` from the template in `../readme/IMPLEMENTATION_NOTES.md` when it is missing. Link `impldocs/README.md` from the project `README.md`. Link `../readme/IMPLEMENTATION_NOTES.md` from the project `AGENTS.md` and state that non-trivial changes update their note in the same branch and pull request. Remove any deviation that says `impldocs/` is not adopted.
   - Record every deviation from the standard, or state that there are none.
   - If the project has no `AGENTS.md`, create one from its documented facts. Report any required field the repository does not document.
   - Check the project baseline in `CONVENTIONS.md` and report missing items.
   - Leave these documentation edits uncommitted for review. Do not commit or push a project repository unless asked.
   - Run `doctor.sh` or `doctor.ps1` from `readme/` and include every MISSING or OUTDATED result in the report.
7. If you ask for a pull request, create a branch in the project, commit the integration edits, open the pull request, and attach the evidence using the project's evidence workflow. Otherwise leave the edits uncommitted.
8. Check the repository host against the baseline in `CONVENTIONS.md`. Report the current state and every gap. Do not change host settings without explicit approval.
9. Check that the pstack mode is available in the current harness. If it is not, report the install command from the [Agent standard](#agent-standard) section and stop that part.
10. If a step requires your action (accounts, secrets, hardware, external services, payments, or admin access), stop and tell you exactly what is needed.
11. Do not run project commands from `readme/` or the workspace root.
12. Report back per repository with:
    - what was set up;
    - the evidence path or link;
    - which integration edits were made and which are still missing;
    - which doctor checks are still MISSING or OUTDATED;
    - what still needs your action, such as accounts, secrets, hardware, external services, or host settings;
    - how to run each repository.

There is no workspace setup script. Setup belongs to each project repository, and the agent performs the integration from this checklist.

If you are not using an agent, do the same manually: open each project repository's `README.md` and `AGENTS.md`, follow its setup section, capture evidence, and add the links, fields, and `impldocs/` files required by `CONVENTIONS.md`.

## Session start

At the start of every new session, update the guide and every project repository before other work.

1. List the guide repository and every project repository in the workspace folder.
2. Fetch each repository.
3. If a repository is on `main` and its worktree is clean, run `git pull --ff-only`.
4. Leave any other repository unchanged and report it with the reason.
5. From the guide, run `./doctor.sh --fetch` or `.\doctor.ps1 -Fetch` and report every MISSING or OUTDATED result.

Never discard local work, force-push, or merge branches to make a repository clean.

## Agent standard

Non-trivial work uses **pstack**, Lauren Tan's engineering skill set. The workflow is the standard. Installation is specific to each developer's harness, so it stays outside the repos.

Install pstack once per harness. Do not install multiple copies in the same harness.

| Harness | Install | Start a task |
|---|---|---|
| Cursor | `/add-plugin pstack` | `/poteto-mode` |
| Claude Code | `/plugin marketplace add cursor/plugins`, then `/plugin install pstack@cursor-plugins` | `/pstack:poteto-mode` |
| Codex | `npx open-pstack`, select Codex | `poteto-mode` or the installed skill |
| OpenCode | `opencode plugin add opencode-pstack` | `/setup-pstack`, then `/poteto-mode` |
| Antigravity (`agy`) | `npx open-pstack`, select Antigravity | the installed `poteto-mode` skill |
| Other Agent Skills harness | `npx open-pstack` or a maintained port | load `poteto-mode` |

Cursor and Claude Code use the upstream pstack. The Codex, OpenCode, Antigravity, and cross-harness adapters are unofficial ports; review and pin them. If your harness has no pstack adapter, follow the same principles and verification manually and say so.

Model roles are per developer and subscription. Run the harness's pstack setup command after installation; do not commit model choices to this repository.

### Using pstack

Users do not need to learn every skill. Install it once, run setup once, then start non-trivial work with the mode command from the table. The mode chooses the playbook and loads the skills it needs.

- Use normal chat for small or mechanical tasks.
- Use the pstack mode for features, bug fixes, refactors, investigations, and any change that needs verification.
- Let the mode choose the skills. Do not manually call individual skills unless you are debugging the workflow.
- Approve or deny permission prompts. Pstack's guardrails ask before destructive commands; a client that auto-approves prompts bypasses those questions.
- Auto-invocation is harness-dependent. Treat explicit mode invocation as the standard.

Each project repository's own `AGENTS.md` still owns its stack, setup, tests, and deployment requirements.

## Workspace conventions

[`CONVENTIONS.md`](./CONVENTIONS.md) defines the default process for every project in the workspace. It covers issues, branches, commits, pull requests, review, quality gates, releases, cross-repository changes, and agent skills.

A project follows these rules unless its own `AGENTS.md` records a deviation and the reason. Project repositories link to `CONVENTIONS.md`; they do not copy it.

Say **“set me up”** to integrate the link, the project fields, the baseline check, and the evidence capture in each project. The setup scripts handle repository selection and the baseline audit. The doctor verifies the result and prints a fix for each gap. The checklist reports host settings and missing facts that need your action.

## Implementation notes and plans

[`IMPLEMENTATION_NOTES.md`](./IMPLEMENTATION_NOTES.md) defines the required `impldocs/` standard for every project repository. It records implementation decisions and future plans, and it includes templates for one note per initiative and an index.

Every project has `impldocs/README.md`, links it from its `README.md`, and links `../readme/IMPLEMENTATION_NOTES.md` from its `AGENTS.md`. The note lives in Git with the code, so local and remote agents follow the same rule. Non-trivial changes update the note and index in the same pull request. Say **“set me up”** to add this standard to a project.

## Repository files

The guide tracks these files:

| File | Purpose |
|---|---|
| `README.md` | This guide. |
| `AGENTS.md` | Agent instructions, including the “set me up” checklist. |
| `CONVENTIONS.md` | Shared development process for every project. |
| `.gitignore` | Ignores local files, OS noise, and Node tooling. |
| `LICENSE` | MIT license. |
| `DEPLOYMENT.md` | Shared Dokploy deployment runbook. |
| `IMPLEMENTATION_NOTES.md` | Required standard and templates for project implementation notes and future plans. |
| `setup.sh` | Setup helper for Linux and macOS. |
| `setup.ps1` | Setup helper for Windows PowerShell. |
| `doctor.sh` | Setup check for Linux and macOS. |
| `doctor.ps1` | Setup check for Windows PowerShell. |
| `package.json` | Optional screenshot helper metadata. |
| `package-lock.json` | Pinned screenshot helper dependency. |
| `scripts/screenshot.mjs` | Optional Playwright screenshot command. |

`node_modules/` is local and ignored.

## Adding repositories

From the workspace folder, clone each repository next to `readme`:

```bash
cd <workspace>
git clone <repository-url>
```

Each top-level directory other than `readme` is an independent repository. The workspace guide does not track them, so there is no repository list to update.

If a repository is private, authenticate with its host first.

## Running and developing

Each project repository owns its run, test, build, and deploy commands.

1. `cd` into the project repository.
2. Read its `README.md` and `AGENTS.md`.
3. Run the documented commands from that repository.

Do not run project commands from the workspace root or from `readme/`.

## Future development

### Daily loop

1. Run the [session start](#session-start) update for the guide and every project repository.
2. Pick the repository that owns the change.
3. Read that repository's `README.md` and `AGENTS.md`.
4. Create a branch inside that repository following [`CONVENTIONS.md`](./CONVENTIONS.md).
5. Develop, run, and test from that repository.
6. Commit, push, and open a pull request in that repository following the same conventions.

### Cross-repository changes

- Follow [`CONVENTIONS.md`](./CONVENTIONS.md) for the rollout order and compatibility rules.
- The owning repository defines the contract and its documentation.
- Do not add cross-repository assumptions to `readme/`.

### Adding or removing a repository

- Add: from the workspace folder, clone it into a new top-level directory. No change to `readme/`.
- Remove: delete the top-level directory. No change to `readme/`.
- Never record a repository list in `readme/`.

### Updating dependencies

Each project repository owns its lockfile, dependency upgrades, and tests.

### Reusing this workspace

Create a new workspace folder and clone this repository into it as `readme`:

```bash
mkdir <workspace>
cd <workspace>
git clone <workspace-repository-url> readme
```

There are no project-specific values to replace. Keep the tracked files to the guide and setup tools listed in [Repository files](#repository-files) unless the user explicitly asks for more.

## Deployment

Each project repository deploys independently with its own pipeline, environment, secrets, and release process. `readme/` never deploys.

See the shared [deployment runbook](./DEPLOYMENT.md) for the Dokploy topology, image promotion, migrations, health checks, rollback, backups, and first-deploy checklist.

## Rules

- The workspace folder is not a Git repository. Never run `git init` there.
- `readme/` is the workspace guide repository. Keep it project-agnostic: no repository names, stack names, ports, service names, or project setup commands.
- `readme/` contains only the guide files and setup tools listed in [Repository files](#repository-files).
- Setup and doctor scripts stay workspace-level. They may clone and audit repositories, but they must not run project commands or edit project files.
- Do not add project code, environment files, migrations, or deployment manifests to `readme/`.
- Each project repository is independent. Commit, push, test, run, and deploy it from its own directory.
- Do not add project repositories or local files to `readme/`.

## Troubleshooting

**The workspace guide is missing.** Clone this repository into the workspace folder as `readme`.

**No project repositories are present.** Clone them next to `readme/`. The agent cannot guess their URLs.

**A repository's setup is unclear.** Read its documentation. If it is still unclear, ask the repository owner or the user.

**An agent invents commands or services.** Stop it and require it to follow the repository's own documentation.

**An agent treats `readme/` as a project.** Point it to the workspace layout: `readme/` holds the guide only.

**A project is missing the workspace standard.** Say “set me up” again. The agent adds the link, reports the fields it cannot document, and lists the host settings that still need action.

**A setup check fails.** Run `doctor.sh` or `doctor.ps1` from `readme/`. Each MISSING or OUTDATED item prints a fix. Re-run the doctor after the fix.

**A project has no way to capture a screenshot.** Use the project's browser test tool, the workspace `npm run screenshot` command, or the browser tool in your agent harness. If none works, report the gap and propose the tool in that project. Keep project-specific dependencies in that project.

## License

MIT. See [`LICENSE`](./LICENSE).
