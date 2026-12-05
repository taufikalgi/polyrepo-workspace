# AGENTS.md - Development Workspace

This root is project-agnostic. It contains no project code, no setup script, and no assumptions about any repository's stack or commands.

## Magic word

When the user says **“set me up”**, follow this checklist:

1. List the top-level directories in this workspace, ignoring hidden entries. Treat a directory as a repository only if it has its own Git history or project docs.
2. If no repositories are present, ask the user for their URLs. Do not invent repository names or URLs.
3. For each repository, read its `README.md`, `AGENTS.md`, and any setup documentation.
4. Follow that repository's own setup requirements in the order its docs specify.
5. Do not assume a language, framework, package manager, service, port, or command that the repository does not document.
6. If a step requires the user's action (accounts, secrets, hardware, external services, payments), stop and tell the user exactly what is needed.
7. Do not run project commands from the root.
8. Report back per repository: what was set up, what still needs the user, and how to run it.

If a repository has no setup instructions, say so and ask the user how to proceed.

## Agent standard

- Use pstack for non-trivial engineering work. Load `pstack-poteto-mode` when available, or use the `poteto-agent` subagent.
- Do not wait for the user to name individual skills. Let pstack mode choose the playbook and skills. Small or mechanical tasks can stay in normal chat.
- Install only the adapter for the current harness; see `README.md`. Do not install multiple pstack copies in one harness.
- If the harness has no pstack adapter, follow the same principles and verification manually and say so.
- Follow pstack's verification, principles, and commit discipline.
- Do not vendor pstack into this repo.

## Rules

- The root only contains `README.md`, `AGENTS.md`, `.gitignore`, `LICENSE`, and `DEPLOYMENT.md`.
- Keep commits small and focused. Do not mix unrelated changes or repositories.
- Keep the root project-agnostic. Never add repository names, stack names, ports, service names, setup commands, or project-specific notes.
- Never add project code, environment files, scripts, configuration, migrations, or deployment manifests here.
- Each repository is independent. Commit, push, test, run, and deploy it from its own directory.
- Read a repository's own docs before changing it.
- Do not commit cloned repositories or local files.
- Do not add a root setup script unless the user explicitly asks for one.

## Adding or removing repositories

- Add: clone the repository into a new top-level directory. No root change is needed.
- Remove: delete the top-level directory. No root change is needed.
- Never assume a repository list; inspect the workspace each time.

## Future development

- Follow the workflow documented in `README.md`.
- Follow each repository's own `AGENTS.md` for architecture, tests, and deployment.
- Keep cross-repository contract changes in the owning repositories, in the order their docs specify.

## Reuse

This root is already project-agnostic. To reuse it, copy it as a template. There are no project-specific values to replace.
