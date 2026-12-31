#!/usr/bin/env bash
# Workspace setup helper. Clones project repositories beside the guide,
# audits them against the workspace baseline, and optionally installs the
# screenshot helper. It never runs project commands or edits project files.

SCRIPT_PATH="${BASH_SOURCE[0]:-$0}"
SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
WORKSPACE_ROOT="$(dirname "$SCRIPT_DIR")"
GUIDE_NAME="$(basename "$SCRIPT_DIR")"
WITH_SCREENSHOT=0
URLS=()

usage() {
  cat <<'USAGE'
Usage: setup.sh [--with-screenshot] [repository-url ...]

Clones project repositories beside this guide and audits each one against
the workspace baseline. With no URL arguments and an interactive terminal,
it prompts for one URL per line until an empty line.

Options:
  --with-screenshot  Install the optional Playwright screenshot helper
                     from this guide directory (npm ci or npm install,
                     then npx playwright install chromium).
  -h, --help         Show this help.

Examples:
  setup.sh https://example.com/team/project.git
  setup.sh --with-screenshot https://example.com/team/project.git

The workspace root is the parent of this guide directory. The guide
directory should be named "readme" because project AGENTS.md files link to
../readme/CONVENTIONS.md.
USAGE
}

is_git_worktree() {
  [ -d "$1" ] || return 1
  git -C "$1" rev-parse --is-inside-work-tree >/dev/null 2>&1
}

project_dirs() {
  for dir in "$WORKSPACE_ROOT"/*; do
    [ -d "$dir" ] || continue
    [ "$dir" = "$SCRIPT_DIR" ] && continue
    if is_git_worktree "$dir"; then
      printf '%s\n' "$dir"
    fi
  done
}

audit_repo() {
  dir="$1"
  name="$(basename "$dir")"

  branch="$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null)"
  [ -n "$branch" ] || branch="unknown"

  if [ -z "$(git -C "$dir" status --porcelain 2>/dev/null)" ]; then
    state="clean"
  else
    state="dirty"
  fi

  origin="$(git -C "$dir" config --get remote.origin.url 2>/dev/null)"
  [ -n "$origin" ] || origin="none"

  if [ -f "$dir/AGENTS.md" ]; then
    agents="yes"
    if grep -q 'CONVENTIONS.md' "$dir/AGENTS.md" 2>/dev/null; then
      agents="$agents (links CONVENTIONS.md)"
    else
      agents="$agents (no CONVENTIONS.md link)"
    fi
    if grep -q 'IMPLEMENTATION_NOTES.md' "$dir/AGENTS.md" 2>/dev/null; then
      agents="$agents (links IMPLEMENTATION_NOTES.md)"
    else
      agents="$agents (no IMPLEMENTATION_NOTES.md link)"
    fi
  else
    agents="missing"
  fi

  if [ -f "$dir/README.md" ]; then
    if grep -q 'impldocs/README.md' "$dir/README.md" 2>/dev/null; then
      readme="yes (links impldocs/README.md)"
    else
      readme="yes (no impldocs/README.md link)"
    fi
  else
    readme="missing"
  fi
  if [ -f "$dir/impldocs/README.md" ]; then impldocs="yes"; else impldocs="missing"; fi
  if [ -f "$dir/.env.example" ]; then envfile="yes"; else envfile="missing"; fi

  if [ -d "$dir/.github/workflows" ] || [ -f "$dir/.gitlab-ci.yml" ]; then
    ci="yes"
  else
    ci="missing"
  fi

  printf '  %s\n' "$name"
  printf '    branch: %s\n' "$branch"
  printf '    status: %s\n' "$state"
  printf '    origin: %s\n' "$origin"
  printf '    AGENTS.md: %s\n' "$agents"
  printf '    README.md: %s\n' "$readme"
  printf '    impldocs: %s\n' "$impldocs"
  printf '    .env.example: %s\n' "$envfile"
  printf '    CI: %s\n' "$ci"
}

clone_url() {
  url="$1"
  [ -n "$url" ] || return 0
  name="$(basename "${url%/}")"
  name="${name%.git}"
  target="$WORKSPACE_ROOT/$name"

  if [ -e "$target" ]; then
    printf '  skip %s (already exists)\n' "$name"
    return 0
  fi

  if git clone "$url" "$target"; then
    printf '  cloned %s\n' "$name"
  else
    printf '  error: failed to clone %s\n' "$url" >&2
  fi
}

tool_status() {
  for tool in git gh node npm; do
    if command -v "$tool" >/dev/null 2>&1; then
      version="$("$tool" --version 2>/dev/null | head -n 1)"
      [ -n "$version" ] || version="unknown"
      printf '  %s: %s\n' "$tool" "$version"
    else
      printf '  %s: missing\n' "$tool"
    fi
  done
}

for arg in "$@"; do
  case "$arg" in
    -h|--help)
      usage
      exit 0
      ;;
    --with-screenshot)
      WITH_SCREENSHOT=1
      ;;
    -*)
      printf 'error: unknown option %s\n\n' "$arg" >&2
      usage >&2
      exit 2
      ;;
    *)
      URLS+=("$arg")
      ;;
  esac
done

if [ "$GUIDE_NAME" != "readme" ]; then
  printf 'warning: guide directory is "%s", not "readme". Project AGENTS.md files link to ../readme/CONVENTIONS.md.\n' "$GUIDE_NAME" >&2
fi

if ! command -v git >/dev/null 2>&1; then
  printf 'error: git is required but was not found on PATH.\n' >&2
  exit 1
fi

if [ "${#URLS[@]}" -eq 0 ] && [ -t 0 ]; then
  printf 'Enter a repository URL per line. Empty line to finish.\n'
  while IFS= read -r line; do
    [ -z "$line" ] && break
    URLS+=("$line")
  done
fi

printf 'Workspace root: %s\n' "$WORKSPACE_ROOT"
printf 'Guide directory: %s\n' "$SCRIPT_DIR"

printf '\nProject repositories:\n'
dirs="$(project_dirs)"
if [ -z "$dirs" ]; then
  printf '  none\n'
else
  printf '%s\n' "$dirs" | while IFS= read -r dir; do
    printf '  %s\n' "$(basename "$dir")"
  done
fi

if [ "${#URLS[@]}" -gt 0 ]; then
  printf '\nCloning:\n'
  for url in "${URLS[@]}"; do
    clone_url "$url"
  done
fi

printf '\nAudit:\n'
dirs="$(project_dirs)"
if [ -z "$dirs" ]; then
  printf '  none\n'
else
  printf '%s\n' "$dirs" | while IFS= read -r dir; do
    audit_repo "$dir"
  done
fi

printf '\nTools:\n'
tool_status

if [ "$WITH_SCREENSHOT" -eq 1 ]; then
  printf '\nScreenshot helper:\n'
  if ! command -v npm >/dev/null 2>&1; then
    printf '  npm: missing, skipping screenshot helper install.\n'
  else
    if [ -f "$SCRIPT_DIR/package-lock.json" ]; then
      npm_command="ci"
    else
      npm_command="install"
    fi
    if ( cd "$SCRIPT_DIR" && npm "$npm_command" ); then
      printf '  npm dependencies: ok\n'
      if ( cd "$SCRIPT_DIR" && npx playwright install chromium ); then
        printf '  playwright chromium: ok\n'
      else
        printf '  playwright chromium: failed\n' >&2
      fi
    else
      printf '  npm dependencies: failed\n' >&2
    fi
  fi
fi

cat <<'NEXT'

Next steps:
  1. Read each project's README.md and AGENTS.md before running anything.
  2. Run each project's own setup from its own directory.
  3. In each AGENTS.md, add links to ../readme/CONVENTIONS.md and ../readme/IMPLEMENTATION_NOTES.md, adopt impldocs/, and add any fields the baseline requires.
  4. Capture evidence with the project's own tool, or with this guide's helper:
       npm run screenshot -- <url> <output.png>
  5. Use the "set me up" agent checklist in README.md to finish the audit.
NEXT
