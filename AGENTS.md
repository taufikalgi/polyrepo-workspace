# AGENTS.md - Development Workspace

This repository (`readme/`) is the workspace guide, not a project. The workspace folder that contains it is a plain folder, not a Git repository. Each project repository is a sibling of `readme/` with its own Git history.

## Workspace layout

```text
<workspace>/
├── readme/     # this repository: workspace guide
├── <project-a>/
└── <project-b>/
```

## Session start

At the start of every new session, update the guide and every project repository before other work.

1. List the guide repository and every project repository in the workspace folder.
2. Fetch each repository.
3. If a repository is on `main` and its worktree is clean, run `git pull --ff-only`.
4. Leave any other repository unchanged and report it with the reason.
5. Run `doctor.sh --fetch` or `doctor.ps1 -Fetch` from the guide and report every MISSING or OUTDATED result.

Never discard local work, force-push, or merge branches to make a repository clean.

## Magic word

When the user says **“set me up”**, follow this checklist. It works from the workspace folder or from inside `readme/`.

1. Treat `readme/` as the workspace guide repository, not a project. If the current directory is `readme/` or inside it, use the directory that contains `readme/` as the workspace folder.
2. List the top-level directories in the workspace folder, ignoring hidden entries. Treat a directory as a project repository only if it has its own Git history or project docs. Ask the user which repositories to set up. Accept one repository, a list, or a mix of existing directories and new repository URLs. Include an "all existing" option. If the user already named repositories, use that list. Clone new repositories beside `readme/`, never inside it. Do not invent repository names or URLs.
3. For each selected repository, read its `README.md`, `AGENTS.md`, and any setup documentation.
4. Follow that repository's own setup requirements in the order its docs specify. Do not assume a language, framework, package manager, service, port, or command that the repository does not document.
5. Capture evidence after setup. For a UI, take a screenshot of the running app. For an API or CLI, capture the command or request and its output. Follow the Evidence section in `CONVENTIONS.md`. Save the evidence outside `readme/` and outside the project's tracked files unless the project documents an evidence path. Include the path or link in the report.
6. Integrate the workspace standard from `CONVENTIONS.md` in each project:
   - Link the workspace guide's `CONVENTIONS.md` from the project's `AGENTS.md` (normally `../readme/CONVENTIONS.md`). Add missing fields without replacing the project's existing rules.
   - Add the fields that `CONVENTIONS.md` requires, using only facts the repository documents.
   - Adopt the implementation notes standard. Create `impldocs/README.md` from the template in `../readme/IMPLEMENTATION_NOTES.md` when it is missing. Link `impldocs/README.md` from the project `README.md`. Link `../readme/IMPLEMENTATION_NOTES.md` from the project `AGENTS.md` and state that non-trivial changes update their note in the same branch and pull request. Remove any deviation that says `impldocs/` is not adopted.
   - Record every deviation from the standard, or state that there are none.
   - If the project has no `AGENTS.md`, create one from its documented facts. Report any required field the repository does not document.
   - Check the project baseline in `CONVENTIONS.md` and report missing items.
   - Leave these documentation edits uncommitted for review. Do not commit or push a project repository unless the user asks.
   - Run `doctor.sh` or `doctor.ps1` from `readme/` and include every MISSING or OUTDATED result in the report.
7. If the user asks for a pull request, create a branch in the project, commit the integration edits, open the pull request, and attach the evidence using the project's evidence workflow. Otherwise leave the edits uncommitted.
8. Check the repository host against the baseline in `CONVENTIONS.md`. Report the current state and every gap. Do not change host settings without explicit approval.
9. Check that the pstack mode is available in the current harness. If it is not, report the install command from `README.md` and stop that part.
10. If a step requires the user's action (accounts, secrets, hardware, external services, payments, or admin access), stop and tell the user exactly what is needed.
11. Do not run project commands from `readme/` or the workspace root.
12. Report back per repository: what was set up, the evidence path or link, which integration edits were made and which are still missing, the doctor result, what still needs the user, and how to run it.

If a project repository has no setup instructions, say so and ask the user how to proceed.

## Agent standard

- Use pstack for non-trivial engineering work. Load `pstack-poteto-mode` when available, or use the `poteto-agent` subagent.
- Do not wait for the user to name individual skills. Let pstack mode choose the playbook and skills. Small or mechanical tasks can stay in normal chat.
- Install only the adapter for the current harness; see `README.md`. Do not install multiple pstack copies in one harness.
- If the harness has no pstack adapter, follow the same principles and verification manually and say so.
- Follow pstack's verification, principles, and commit discipline.
- Follow `CONVENTIONS.md` for issues, branches, commits, pull requests, review, releases, and cross-repository changes.
- Each project `AGENTS.md` links to `../readme/CONVENTIONS.md` and records its stack, commands, local skills, risky paths, and any deviation from the shared process. Project skills live in the project repository.
- Every project follows `IMPLEMENTATION_NOTES.md`, keeps `impldocs/README.md`, links the index from `README.md`, and links `../readme/IMPLEMENTATION_NOTES.md` from `AGENTS.md` with the note rule. The instructions live in Git, so every harness follows the same files.
- Do not vendor pstack into this repository.

## Rules

- The workspace folder is not a Git repository. Do not run `git init` there.
- This repository (`readme/`) contains only the guide files and setup tools listed in `README.md`.
- Keep commits small and focused. Do not mix unrelated changes or repositories.
- Keep this repository project-agnostic. Never add repository names, stack names, ports, service names, project setup commands, or project-specific notes.
- Setup scripts stay workspace-level. They may clone and audit repositories, but they must not run project commands or edit project files.
- Do not add project code, environment files, migrations, or deployment manifests to this repository.
- Each project repository is independent. Commit, push, test, run, and deploy it from its own directory.
- Read a project repository's own docs before changing it.
- Do not add project repositories or local files to this repository.
- Keep `setup.sh`, `setup.ps1`, `doctor.sh`, and `doctor.ps1` behavior in sync. Keep dependencies workspace-level and optional.

## Adding or removing project repositories

- Add: from the workspace folder, clone the repository into a new top-level directory. No change to this repository is needed.
- Remove: delete the top-level directory. No change to this repository is needed.
- Never assume a repository list; inspect the workspace folder each time.

## Future development

- Follow the workflow documented in `README.md` and `CONVENTIONS.md`.
- Update `README.md`, `AGENTS.md`, and `CONVENTIONS.md` together when the file set or the rules change.
- Update the setup and doctor scripts when a baseline item or audit field changes.
- Follow each project repository's own `AGENTS.md` for architecture, tests, and deployment.
- Keep cross-repository contract changes in the owning repositories, in the order their docs specify.
- Do not put cross-repository assumptions in this repository.

## Reuse

Create a new workspace folder and clone this repository into it as `readme`. There are no project-specific values to replace.
