#!/usr/bin/env bash
# Read-only workspace doctor. Reports whether the guide, its tooling, the
# screenshot helper, and each project repository match the workspace baseline.
# It never prompts, clones, installs, edits files, or changes host settings.

SCRIPT_PATH="${BASH_SOURCE[0]:-$0}"
SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
WORKSPACE_ROOT="$(dirname "$SCRIPT_DIR")"
GUIDE="$SCRIPT_DIR"
FETCH=0

OK_COUNT=0
MISSING_COUNT=0
OUTDATED_COUNT=0
WARN_COUNT=0
REQUIRED_FAILED=0

usage() {
  cat <<'USAGE'
Usage: doctor.sh [--fetch] [--help]

Checks the workspace without changing anything: the guide directory, its
required and optional files, tooling, the screenshot helper, and every
project repository. Each check prints OK, MISSING, OUTDATED, or WARN and a
concrete fix.

Options:
  --fetch     Run git fetch --quiet for the guide and projects first.
  -h, --help  Show this help.

Exit codes:
  0  every required check passed or warned
  1  a required check is MISSING or OUTDATED
  2  unknown option or usage error
USAGE
}

record() {
  local status="$1" required="$2" label="$3" fix="${4:-}"
  local suffix=""

  if [ "$required" = "no" ] && [ "$status" != "OK" ]; then
    suffix=" (optional)"
  fi
  printf '[%s] %s%s\n' "$status" "$label" "$suffix"

  case "$status" in
    OK) OK_COUNT=$((OK_COUNT + 1)) ;;
    MISSING) MISSING_COUNT=$((MISSING_COUNT + 1)) ;;
    OUTDATED) OUTDATED_COUNT=$((OUTDATED_COUNT + 1)) ;;
    WARN) WARN_COUNT=$((WARN_COUNT + 1)) ;;
  esac

  if [ "$status" != "OK" ] && [ -n "$fix" ]; then
    printf '  fix: %s\n' "$fix"
  fi

  if [ "$required" = "yes" ] && { [ "$status" = "MISSING" ] || [ "$status" = "OUTDATED" ]; }; then
    REQUIRED_FAILED=1
  fi
}

is_git_worktree() {
  [ -d "$1" ] || return 1
  command -v git >/dev/null 2>&1 || return 1
  [ "$(git -C "$1" rev-parse --is-inside-work-tree 2>/dev/null)" = "true" ]
}

clean_tree() {
  [ -z "$(git -C "$1" status --porcelain 2>/dev/null)" ]
}

compare_upstream() {
  local dir="$1" required="$2" label="$3" push_fix="$4"
  local upstream counts ahead behind

  if upstream="$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)"; then
    counts="$(git -C "$dir" rev-list --left-right --count 'HEAD...@{u}' 2>/dev/null)"
    if [ -z "$counts" ]; then
      record WARN "$required" "$label: cannot compare with $upstream" 'run git fetch --quiet and retry'
      return
    fi
    ahead="${counts%%[[:space:]]*}"
    behind="${counts##*[[:space:]]}"
    if [ "${behind:-0}" -gt 0 ]; then
      record OUTDATED "$required" "$label is behind $upstream by $behind commit(s)" "git -C \"$dir\" pull --ff-only"
    elif [ "${ahead:-0}" -gt 0 ]; then
      record WARN "$required" "$label is ahead of $upstream by $ahead commit(s)" "$push_fix"
    else
      record OK "$required" "$label is up to date with $upstream"
    fi
  else
    record WARN "$required" "$label has no upstream tracking branch" 'set an upstream branch'
  fi
}

for arg in "$@"; do
  case "$arg" in
    --fetch)
      FETCH=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'error: unknown option %s\n\n' "$arg" >&2
      usage >&2
      exit 2
      ;;
  esac
done

printf 'Guide: %s\n' "$GUIDE"
printf 'Workspace: %s\n' "$WORKSPACE_ROOT"
if [ "$FETCH" -eq 0 ]; then
  printf 'note: remote status uses the last fetch. Pass --fetch to refresh.\n'
fi

printf '\nGuide:\n'

guide_name="$(basename "$GUIDE")"
if [ "$guide_name" = "readme" ]; then
  record OK yes 'directory basename is "readme"'
else
  record MISSING yes "directory basename is \"$guide_name\", not \"readme\"" 'rename the guide directory to readme'
fi

for file in README.md AGENTS.md CONVENTIONS.md DEPLOYMENT.md IMPLEMENTATION_NOTES.md LICENSE .gitignore setup.sh setup.ps1 doctor.sh doctor.ps1; do
  if [ -f "$GUIDE/$file" ]; then
    record OK yes "required file $file"
  else
    record MISSING yes "required file $file" "git -C \"$GUIDE\" checkout -- $file"
  fi
done

for file in package.json package-lock.json scripts/screenshot.mjs; do
  if [ -f "$GUIDE/$file" ]; then
    record OK no "optional file $file"
  else
    record MISSING no "optional file $file" "git -C \"$GUIDE\" checkout -- $file, or run the screenshot install"
  fi
done

guide_is_git=0
if is_git_worktree "$GUIDE"; then
  guide_is_git=1
  record OK yes 'guide is a Git worktree'
else
  record MISSING yes 'guide is a Git worktree' 'clone the guide repository into this workspace'
fi

if [ "$guide_is_git" -eq 1 ]; then
  if clean_tree "$GUIDE"; then
    record OK yes 'guide working tree is clean'
  else
    record WARN yes 'guide working tree has uncommitted changes' "commit or stash changes in $GUIDE"
  fi

  branch="$(git -C "$GUIDE" rev-parse --abbrev-ref HEAD 2>/dev/null)"
  if [ "$branch" = "main" ]; then
    record OK yes 'guide branch is main'
  else
    record WARN yes "guide branch is ${branch:-unknown}, not main" "git -C \"$GUIDE\" switch main"
  fi

  if [ "$FETCH" -eq 1 ]; then
    git -C "$GUIDE" fetch --quiet 2>/dev/null
  fi
  compare_upstream "$GUIDE" yes 'guide' 'push the guide commits'
fi

printf '\nTools:\n'

if command -v git >/dev/null 2>&1; then
  record OK yes "$(git --version 2>/dev/null | head -n 1)"
else
  record MISSING yes 'git is not on PATH' 'install Git from https://git-scm.com'
fi

if command -v node >/dev/null 2>&1; then
  node_version="$(node --version 2>/dev/null)"
  node_major="${node_version#v}"
  node_major="${node_major%%.*}"
  if [[ "$node_major" =~ ^[0-9]+$ ]] && [ "$node_major" -ge 20 ]; then
    record OK no "node $node_version"
  else
    record OUTDATED no "node ${node_version:-unknown} is older than 20" 'install Node 20 or later from https://nodejs.org'
  fi
else
  record MISSING no 'node is not on PATH' 'install Node 20 or later from https://nodejs.org'
fi

if command -v npm >/dev/null 2>&1; then
  record OK no "npm $(npm --version 2>/dev/null | head -n 1)"
else
  record MISSING no 'npm is not on PATH' 'install npm with Node'
fi

if command -v gh >/dev/null 2>&1; then
  record OK no "$(gh --version 2>/dev/null | head -n 1)"
else
  record MISSING no 'gh is not on PATH' 'install GitHub CLI from https://cli.github.com'
fi

if [ -d "$GUIDE/node_modules/playwright" ]; then
  record OK no 'screenshot helper (node_modules/playwright)'
else
  record MISSING no 'screenshot helper (node_modules/playwright)' "cd \"$GUIDE\" && npm ci && npx playwright install chromium (this also installs the Chromium browser)"
fi

printf '\nProjects:\n'

projects=()
for dir in "$WORKSPACE_ROOT"/*; do
  [ -d "$dir" ] || continue
  [ "$dir" = "$GUIDE" ] && continue
  if is_git_worktree "$dir"; then
    projects+=("$dir")
  fi
done

if [ "${#projects[@]}" -eq 0 ]; then
  record MISSING yes 'no project repositories beside the guide' 'clone a repository beside readme with setup.sh or git clone'
fi

for project in "${projects[@]}"; do
  name="$(basename "$project")"

  printf '\nProject: %s\n' "$name"

  if [ -f "$project/README.md" ]; then
    record OK yes "$name README.md exists"
  else
    record MISSING yes "$name README.md is missing" "restore README.md in $project"
  fi

  if [ -f "$project/README.md" ] && grep -Fq 'impldocs/README.md' "$project/README.md"; then
    record OK yes "$name README.md links impldocs/README.md"
  else
    record MISSING yes "$name README.md does not link impldocs/README.md" 'link impldocs/README.md from README.md and run the set-me-up checklist'
  fi

  if [ -f "$project/impldocs/README.md" ]; then
    record OK yes "$name impldocs/README.md exists"
  else
    record MISSING yes "$name impldocs/README.md is missing" 'create impldocs/README.md from ../readme/IMPLEMENTATION_NOTES.md and run the set-me-up checklist'
  fi

  agents_md="$project/AGENTS.md"
  if [ -f "$agents_md" ]; then
    record OK yes "$name AGENTS.md exists"
  else
    record MISSING yes "$name AGENTS.md is missing" 'add an AGENTS.md that links ../readme/CONVENTIONS.md'
  fi

  guide_conventions="$WORKSPACE_ROOT/readme/CONVENTIONS.md"
  if [ -f "$agents_md" ] && grep -Fq '../readme/CONVENTIONS.md' "$agents_md"; then
    if [ -f "$guide_conventions" ]; then
      record OK yes "$name AGENTS.md links ../readme/CONVENTIONS.md"
    else
      record MISSING yes "$name AGENTS.md links ../readme/CONVENTIONS.md but the target is missing" 'update the link to ../readme/CONVENTIONS.md'
    fi
  else
    record MISSING yes "$name AGENTS.md does not link ../readme/CONVENTIONS.md" 'add ../readme/CONVENTIONS.md to AGENTS.md and run the set-me-up checklist'
  fi

  guide_notes="$WORKSPACE_ROOT/readme/IMPLEMENTATION_NOTES.md"
  if [ -f "$agents_md" ] && grep -Fq '../readme/IMPLEMENTATION_NOTES.md' "$agents_md"; then
    if [ -f "$guide_notes" ]; then
      record OK yes "$name AGENTS.md links ../readme/IMPLEMENTATION_NOTES.md"
    else
      record MISSING yes "$name AGENTS.md links ../readme/IMPLEMENTATION_NOTES.md but the target is missing" 'update the link to ../readme/IMPLEMENTATION_NOTES.md'
    fi
  else
    record MISSING yes "$name AGENTS.md does not link ../readme/IMPLEMENTATION_NOTES.md" 'add ../readme/IMPLEMENTATION_NOTES.md and the implementation note rule to AGENTS.md and run the set-me-up checklist'
  fi

  if [ -f "$project/.env.example" ]; then
    record OK no "$name .env.example exists"
  else
    record MISSING no "$name .env.example is missing" 'add fake values to .env.example, or record in AGENTS.md why it does not apply'
  fi

  if [ -d "$project/.github/workflows" ] || [ -f "$project/.gitlab-ci.yml" ]; then
    record OK yes "$name CI workflow exists"
  else
    record MISSING yes "$name CI workflow is missing" 'add a CI workflow with the project checks'
  fi

  if clean_tree "$project"; then
    record OK yes "$name working tree is clean"
  else
    record WARN yes "$name working tree has uncommitted changes" 'commit or stash changes before updating'
  fi

  branch="$(git -C "$project" rev-parse --abbrev-ref HEAD 2>/dev/null)"
  if [ "$branch" = "HEAD" ]; then
    record WARN yes "$name has a detached HEAD" 'check out a branch'
  else
    if [ "$FETCH" -eq 1 ]; then
      git -C "$project" fetch --quiet 2>/dev/null
    fi
    compare_upstream "$project" no "$name" 'push the project commits'
  fi

  heuristic_agents=""
  heuristic_conventions=""
  if git -C "$project" ls-files --error-unmatch AGENTS.md >/dev/null 2>&1; then
    heuristic_agents="$(git -C "$project" log -1 --format=%ct -- AGENTS.md 2>/dev/null)"
  fi
  if git -C "$GUIDE" ls-files --error-unmatch CONVENTIONS.md >/dev/null 2>&1; then
    heuristic_conventions="$(git -C "$GUIDE" log -1 --format=%ct -- CONVENTIONS.md 2>/dev/null)"
  fi
  if [ -n "$heuristic_agents" ] && [ -n "$heuristic_conventions" ]; then
    if [ "$heuristic_conventions" -gt "$heuristic_agents" ]; then
      record OUTDATED no "$name AGENTS.md may be older than the guide CONVENTIONS.md (heuristic)" 'review ../readme/CONVENTIONS.md and update AGENTS.md'
    else
      record OK no "$name AGENTS.md is not older than the guide CONVENTIONS.md (heuristic)"
    fi
  fi
done

printf '\nManual checks:\n'
printf '  [ ] Repository host: protect main, require CI, require one approval, use squash merges, enable secret scanning and dependency alerts (see CONVENTIONS.md).\n'
printf '  [ ] pstack adapter: installed for the current harness (see README.md).\n'
if [ "${#projects[@]}" -eq 0 ]; then
  printf '  [ ] Project AGENTS.md: review stack, commands, local skills, verification, risky paths, deviations, and implementation notes by hand.\n'
else
  for project in "${projects[@]}"; do
    printf '  [ ] %s/AGENTS.md: review stack, commands, local skills, verification, risky paths, deviations, and implementation notes by hand.\n' "$(basename "$project")"
  done
fi

printf '\nSummary:\n'
printf '  OK: %d  MISSING: %d  OUTDATED: %d  WARN: %d\n' "$OK_COUNT" "$MISSING_COUNT" "$OUTDATED_COUNT" "$WARN_COUNT"
if [ "$REQUIRED_FAILED" -eq 0 ]; then
  printf '  Core setup: PASS\n'
else
  printf '  Core setup: FAIL\n'
fi

printf '\nNext improvement: add a --fix mode that applies the safe fixes (restore guide files, pull behind branches, install the screenshot helper).\n'

if [ "$REQUIRED_FAILED" -eq 0 ]; then
  exit 0
fi
exit 1
