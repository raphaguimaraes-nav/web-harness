#!/usr/bin/env bash
# Install or update the harness in a web repo.
#   ./install.sh [path-to-repo]   (defaults to the current directory)
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/template" && pwd)"
ROOT="$(dirname "$SRC")"
VENDOR="$ROOT/vendor/superpowers/skills"
mkdir -p "${1:-.}"
DST="$(cd "${1:-.}" && pwd)"
HARNESS_SKILLS=(review reviewing-pull-requests cypress browser grill-me grilling)
# Superpowers skills that fit AGENTS.md. The rest of vendor/ commits, branches,
# pushes, or loads skills on its own, which AGENTS.md forbids without a request.
VENDOR_SKILLS=(
  brainstorming
  writing-plans
  test-driven-development
  systematic-debugging
  verification-before-completion
  requesting-code-review
  receiving-code-review
  dispatching-parallel-agents
)
# Skills an earlier version of this harness installed. Removed on update.
RETIRED_SKILLS=(
  using-superpowers
  using-git-worktrees
  finishing-a-development-branch
  executing-plans
  subagent-driven-development
  writing-skills
)
MARKER=.agents/.harness-version

if [ "$DST" = "$ROOT" ]; then
  echo "refusing to install into the harness repo itself. Pass the path of a web repo." >&2
  exit 1
fi

echo "harness -> $DST"
[ -f "$DST/package.json" ] || echo "  no package.json in $DST. Check this is the web repo you meant"

mkdir -p /tmp/web-agent-harness-backup
BACKUP="$(mktemp -d "/tmp/web-agent-harness-backup/$(basename "$DST")-$(date +%Y%m%d-%H%M%S)-XXXXXX")"
TOUCHED=(AGENTS.md CLAUDE.md .claude/CLAUDE.md .agents .claude/skills)
BACKED_UP=()
for path in "${TOUCHED[@]}"; do
  [ -e "$DST/$path" ] || continue
  mkdir -p "$BACKUP/$(dirname "$path")"
  cp -R "$DST/$path" "$BACKUP/$path"
  BACKED_UP+=("$path")
done
[ ${#BACKED_UP[@]} -gt 0 ] || rmdir "$BACKUP"
if [ ${#BACKED_UP[@]} -gt 0 ]; then
  echo "  backed up ${BACKED_UP[*]} to $BACKUP"
fi

mkdir -p "$DST/.agents/skills"

copy_skill() {
  local name="$1"
  local from="$2"
  rm -rf "${DST:?}/.agents/skills/$name"
  cp -R "$from" "$DST/.agents/skills/$name"
}

for name in "${HARNESS_SKILLS[@]}"; do
  copy_skill "$name" "$SRC/.agents/skills/$name"
done

if [ -d "$VENDOR" ]; then
  for name in "${VENDOR_SKILLS[@]}"; do
    if [ -d "$VENDOR/$name" ]; then
      copy_skill "$name" "$VENDOR/$name"
    else
      echo "  vendor/superpowers/skills/$name is missing. Not copied" >&2
    fi
  done
else
  echo "  vendor/superpowers/skills is missing. Superpowers skills were not copied" >&2
fi

for name in "${RETIRED_SKILLS[@]}"; do
  if [ -e "$DST/.agents/skills/$name" ]; then
    rm -rf "${DST:?}/.agents/skills/$name"
    echo "  removed .agents/skills/$name, which this harness no longer ships"
  fi
  if [ -L "$DST/.claude/skills/$name" ]; then
    rm "$DST/.claude/skills/$name"
  fi
done

MERGE_NEEDED=false
CREATED=()
if [ ! -f "$DST/AGENTS.md" ] || cmp -s "$SRC/AGENTS.md" "$DST/AGENTS.md"; then
  cp "$SRC/AGENTS.md" "$DST/AGENTS.md"
  echo "  wrote AGENTS.md"
elif [ -e "$DST/$MARKER" ] && [ ! -e "$DST/AGENTS.md.new" ]; then
  cp "$SRC/AGENTS.md" "$DST/AGENTS.md"
  echo "  replaced AGENTS.md with this version of the harness"
else
  cp "$SRC/AGENTS.md" "$DST/AGENTS.md.new"
  MERGE_NEEDED=true
  CREATED+=(AGENTS.md.new)
  echo "  kept your AGENTS.md, wrote AGENTS.md.new next to it"
fi

cp "$SRC/.agents/stack.md" "$DST/.agents/stack.md"
echo "  wrote .agents/stack.md"

for f in project.md facts.md review-misses.md; do
  if [ -e "$DST/.agents/$f" ]; then
    echo "  kept your .agents/$f"
  else
    cp "$SRC/.agents/$f" "$DST/.agents/$f"
    echo "  wrote .agents/$f"
  fi
done

# gitlab-project stays TODO until this install can see a GitLab origin, or
# until the person types one. A path that is already filled is left alone.
fill_gitlab_project() {
  local file="$DST/.agents/project.md"
  [ -f "$file" ] || return 0
  grep -q '^gitlab-project: TODO$' "$file" || return 0

  local url="" path="" chosen=""
  url="$(git -C "$DST" remote get-url origin 2>/dev/null || true)"
  case "$url" in
    *gitlab*)
      if [[ "$url" == git@* ]]; then
        path="${url#*:}"
      elif [[ "$url" == http://* || "$url" == https://* ]]; then
        path="${url#*://}"
        path="${path#*/}"
      fi
      path="${path%.git}"
      ;;
  esac

  if [ -t 0 ]; then
    if [ -n "$path" ]; then
      printf 'GitLab project [%s]: ' "$path"
    else
      printf 'GitLab project path (group/project), or empty to leave TODO: '
    fi
    IFS= read -r chosen || chosen=""
    if [ -z "$chosen" ]; then
      chosen="$path"
    fi
  else
    chosen="$path"
  fi

  if [ -z "$chosen" ]; then
    echo "  gitlab-project is still TODO. Set it in .agents/project.md before reviewing a merge request"
    return 0
  fi

  local tmp
  tmp="$(mktemp)"
  awk -v path="$chosen" '
    $0 == "gitlab-project: TODO" { print "gitlab-project: " path; next }
    { print }
  ' "$file" > "$tmp"
  mv "$tmp" "$file"
  echo "  recorded gitlab-project: $chosen"
}

fill_gitlab_project

# Claude Code reads AGENTS.md only when the project has no CLAUDE.md. A project
# that has one gets an import of AGENTS.md at its top, once. The rest is theirs.
import_agents_md() {
  local file="$1"
  local import="$2"
  [ -f "$file" ] || return 0
  if [ -L "$file" ]; then
    if [ "$(realpath "$file" 2>/dev/null)" != "$(realpath "$DST/AGENTS.md" 2>/dev/null)" ]; then
      echo "  ${file#"$DST"/} is a link to another file, not editing it. Add @$import to it yourself"
    fi
    return 0
  fi
  if grep -Eq "(^|[[:space:]])@(\./)?${import//./\.}([[:space:]]|$)" "$file"; then
    echo "  kept your ${file#"$DST"/}, which already imports AGENTS.md"
    return 0
  fi
  local tmp
  tmp="$(mktemp)"
  { printf '@%s\n\n' "$import"; cat "$file"; } > "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp"
  echo "  added @$import to the top of ${file#"$DST"/}, so Claude Code reads AGENTS.md"
}

import_agents_md "$DST/CLAUDE.md" AGENTS.md
import_agents_md "$DST/.claude/CLAUDE.md" ../AGENTS.md
if [ -f "$DST/CLAUDE.local.md" ] && [ ! -f "$DST/CLAUDE.md" ] && [ ! -f "$DST/.claude/CLAUDE.md" ]; then
  echo "  CLAUDE.local.md stops Claude Code from reading AGENTS.md. Add @AGENTS.md to it on each machine that has one"
fi

mkdir -p "$DST/.claude/skills"
LINKED=0
for dir in "$DST/.agents/skills"/*/; do
  [ -d "$dir" ] || continue
  s="$(basename "$dir")"
  link="$DST/.claude/skills/$s"
  if [ -L "$link" ]; then
    ln -sfn "../../.agents/skills/$s" "$link"
  elif [ -e "$link" ]; then
    echo "  .claude/skills/$s is a real directory, not linking. Delete it or rename yours"
    continue
  else
    ln -s "../../.agents/skills/$s" "$link"
  fi
  LINKED=$((LINKED + 1))
done

git -C "$ROOT" describe --always --dirty 2>/dev/null > "$DST/$MARKER" || echo unknown > "$DST/$MARKER"
echo "  recorded harness version $(cat "$DST/$MARKER") in $MARKER"
echo "  linked $LINKED skills into .claude/skills for Claude Code"
echo
echo "AGENTS.md is the contract. Read it before anything else."
echo
echo "Publishing a merge request review still needs the GitLab connector signed in"
echo "on the machine of the person reviewing. This installer does not do that login."
echo
echo "Next, in order:"

step=1
if grep -q 'TODO' "$DST/.agents/project.md"; then
  echo "  $step. Fill the commands in .agents/project.md. Nothing here works until they are real,"
  echo "     and an agent that cannot find them will invent one."
  step=$((step + 1))
fi
if [ "$MERGE_NEEDED" = true ]; then
  echo "  $step. Merge AGENTS.md.new into AGENTS.md, then delete it. From then on the installer"
  echo "     owns AGENTS.md and overwrites it, so keep nothing of yours in there."
  step=$((step + 1))
  echo "  $step. Move what was yours out of it: commands and setup into .agents/project.md,"
  echo "     migrations and anything the code cannot tell you into .agents/facts.md."
  step=$((step + 1))
fi
echo "  $step. Run each command in .agents/project.md once. An alias that does not run is worse than a missing one."
step=$((step + 1))
echo "  $step. Say what you did: what was written, what was kept, what you have not run yet."

if [ ${#BACKED_UP[@]} -gt 0 ]; then
  echo
  echo "To undo this install, run exactly this and nothing else:"
  printf '  rm -rf'
  for path in "${TOUCHED[@]}" ${CREATED[@]+"${CREATED[@]}"}; do printf ' "%s"' "$DST/$path"; done
  printf ' && cp -R "%s/." "%s/"\n' "$BACKUP" "$DST"
  echo "It clears everything this install wrote, then puts back what was here. An empty"
  echo ".claude directory can survive it; nothing else does. The backup lives under /tmp,"
  echo "which the system clears on its own: copy it somewhere else if you may need it later."
fi
