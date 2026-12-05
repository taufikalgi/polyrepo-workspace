# Development Workspace

A project-agnostic workspace for multiple independent Git repositories.

This root contains no project code, no setup script, and no assumptions about languages, frameworks, services, or commands. Each repository is cloned into its own top-level directory and remains an independent Git repo.

## Table of contents

- [Magic word: “set me up”](#magic-word-set-me-up)
- [Agent standard](#agent-standard)
  - [Using pstack](#using-pstack)
- [Root files](#root-files)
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

## Magic word: “set me up”

Say **“set me up”** to your coding agent.

This is the instruction it must follow, not a script:

1. List the top-level directories in this workspace, ignoring hidden entries. Treat a directory as a repository only if it has its own Git history or project docs.
2. If no repositories are present, ask you for the repository URLs. It must not invent them.
3. For each repository, read its `README.md`, `AGENTS.md`, and any setup docs.
4. Follow that repository's own setup requirements in the order its docs specify.
5. Not assume a language, framework, package manager, service, port, or command that the repository does not document.
6. Report back with:
   - what was set up;
   - what still needs your action, such as accounts, secrets, hardware, or external services;
   - how to run each repository.

There is no root setup script. Setup belongs to each repository.

If you are not using an agent, do the same manually: open each repository's `README.md` and `AGENTS.md` and follow its setup section.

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

Model roles are per developer and subscription. Run the harness's pstack setup command after installation; do not commit model choices to this workspace.

### Using pstack

Users do not need to learn every skill. Install it once, run setup once, then start non-trivial work with the mode command from the table. The mode chooses the playbook and loads the skills it needs.

- Use normal chat for small or mechanical tasks.
- Use the pstack mode for features, bug fixes, refactors, investigations, and any change that needs verification.
- Let the mode choose the skills. Do not manually call individual skills unless you are debugging the workflow.
- Approve or deny permission prompts. Pstack's guardrails ask before destructive commands; a client that auto-approves prompts bypasses those questions.
- Auto-invocation is harness-dependent. Treat explicit mode invocation as the standard.

Each repository's own `AGENTS.md` still owns its stack, setup, tests, and deployment requirements.

## Root files

Only five files are tracked:

| File | Purpose |
|---|---|
| `README.md` | This guide. |
| `AGENTS.md` | Agent instructions, including the “set me up” checklist. |
| `.gitignore` | Ignores cloned repositories and local files. |
| `LICENSE` | MIT license. |
| `DEPLOYMENT.md` | Shared Dokploy deployment runbook. |

## Adding repositories

Clone the repositories you need directly into this folder:

```bash
git clone <repository-url>
```

Each top-level directory is an independent repository. The root ignores them. There is no repository list to update.

If a repository is private, authenticate with its host first.

## Running and developing

Each repository owns its run, test, build, and deploy commands.

1. `cd` into the repository.
2. Read its `README.md` and `AGENTS.md`.
3. Run the documented commands from that repository.

Do not run project commands from the root.

## Future development

### Daily loop

1. Pick the repository that owns the change.
2. Read that repository's `README.md` and `AGENTS.md`.
3. Create a branch inside that repository.
4. Develop, run, and test from that repository.
5. Commit and push that repository independently.

### Cross-repository changes

- Follow the contracts and documentation owned by the repositories.
- Update the owning repository first, then its dependents, in the order their docs specify.
- Do not add cross-repository assumptions to the root.

### Adding or removing a repository

- Add: clone it into a new top-level directory. No root configuration change.
- Remove: delete the directory. No root configuration change.

### Updating dependencies

Each repository owns its lockfile, dependency upgrades, and tests.

### Reusing this workspace

This root is already project-agnostic. To reuse it, copy it as a template. There are no project-specific values to replace.

Keep the root to these five files unless the user explicitly asks for more.

## Deployment

Each repository deploys independently with its own pipeline, environment, secrets, and release process. The root never deploys.

See the shared [deployment runbook](./DEPLOYMENT.md) for the Dokploy topology, image promotion, migrations, health checks, rollback, backups, and first-deploy checklist.

## Rules

- Keep the root project-agnostic: no repository names, stack names, ports, service names, or setup commands.
- Do not add project code, environment files, scripts, configuration, or deployment manifests to the root.
- The root contains only this guide, `AGENTS.md`, `.gitignore`, `LICENSE`, and `DEPLOYMENT.md`.
- Do not commit cloned repositories or local files.

## Troubleshooting

**No repositories are present.** Clone the repositories you need first. The agent cannot guess their URLs.

**A repository's setup is unclear.** Read its documentation. If it is still unclear, ask the repository owner or the user.

**An agent invents commands or services.** Stop it and require it to follow the repository's own documentation.

## License

MIT. See [`LICENSE`](./LICENSE).
