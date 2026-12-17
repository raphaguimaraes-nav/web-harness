#!/usr/bin/env bash
# Runs install.sh against throwaway repos and checks what it wrote.
#   tests/install.test.sh
set -uo pipefail

HARNESS="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL="$HARNESS/install.sh"
WORK="$(mktemp -d)"
PREFIX="harness-test-$$"
FAILURES=0
SCENARIO=""
OUTPUT=""
STATUS=0

EXPECTED_SKILLS="brainstorming browser cypress dispatching-parallel-agents grill-me grilling receiving-code-review requesting-code-review review reviewing-pull-requests systematic-debugging test-driven-development verification-before-completion writing-plans"
RETIRED_SKILLS="using-superpowers using-git-worktrees finishing-a-development-branch executing-plans subagent-driven-development writing-skills"

# shellcheck disable=SC2329
cleanup() {
  rm -rf "$WORK"
  rm -rf /tmp/web-agent-harness-backup/"$PREFIX"-*
}
trap cleanup EXIT

scenario() {
  SCENARIO="$1"
}

fail() {
  echo "FAIL [$SCENARIO] $1"
  FAILURES=$((FAILURES + 1))
}

new_repo() {
  local directory="$WORK/$PREFIX-$1"
  mkdir -p "$directory"
  echo "$directory"
}

run_install() {
  OUTPUT="$("$INSTALL" "$1" </dev/null 2>&1)"
  STATUS=$?
}

assert_status() {
  [ "$STATUS" -eq "$1" ] || fail "install.sh exited $STATUS, expected $1. Output: $OUTPUT"
}

assert_file() {
  [ -f "$1" ] || fail "missing file ${1#"$WORK"/}"
}

assert_absent() {
  [ ! -e "$1" ] && [ ! -L "$1" ] || fail "should not exist: ${1#"$WORK"/}"
}

assert_contains() {
  grep -qF -- "$2" "$1" || fail "${1#"$WORK"/} does not contain: $2"
}

assert_not_contains() {
  ! grep -qF -- "$2" "$1" || fail "${1#"$WORK"/} contains: $2"
}

assert_output_contains() {
  case "$OUTPUT" in
    *"$1"*) ;;
    *) fail "output does not contain: $1" ;;
  esac
}

assert_output_not_contains() {
  case "$OUTPUT" in
    *"$1"*) fail "output contains: $1" ;;
    *) ;;
  esac
}

assert_equals() {
  [ "$1" = "$2" ] || fail "$3: got [$1], expected [$2]"
}

names_in() {
  find "$1" -mindepth 1 -maxdepth 1 -exec basename {} \; | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//'
}

installed_skills() {
  names_in "$1/.agents/skills"
}

assert_links_resolve() {
  local link
  for link in "$1"/.claude/skills/*; do
    [ -L "$link" ] || continue
    [ -e "$link" ] || fail "broken link ${link#"$WORK"/}"
  done
}

undo_command() {
  printf '%s\n' "$OUTPUT" | grep -A1 '^To undo this install' | tail -1
}

scenario "clean install"
repo="$(new_repo clean)"
run_install "$repo"
assert_status 0
assert_file "$repo/AGENTS.md"
assert_file "$repo/.agents/stack.md"
assert_file "$repo/.agents/project.md"
assert_file "$repo/.agents/facts.md"
assert_file "$repo/.agents/review-misses.md"
assert_file "$repo/.agents/.harness-version"
assert_absent "$repo/AGENTS.md.new"
assert_absent "$repo/CLAUDE.md"
assert_equals "$(installed_skills "$repo")" "$EXPECTED_SKILLS" "installed skills"
assert_equals "$(names_in "$repo/.claude/skills")" "$EXPECTED_SKILLS" "linked skills"
assert_links_resolve "$repo"
assert_output_not_contains "is missing"
assert_contains "$repo/.agents/project.md" "gitlab-project: TODO"
assert_contains "$repo/AGENTS.md" "This file wins over every skill installed with it."

scenario "re-run keeps team files and replaces harness files"
echo "team note" >> "$repo/.agents/facts.md"
echo "team command" >> "$repo/.agents/project.md"
echo "HARNESS_TEST_MARKER" >> "$repo/AGENTS.md"
echo "HARNESS_TEST_MARKER" >> "$repo/.agents/stack.md"
run_install "$repo"
assert_status 0
assert_contains "$repo/.agents/facts.md" "team note"
assert_contains "$repo/.agents/project.md" "team command"
assert_not_contains "$repo/AGENTS.md" "HARNESS_TEST_MARKER"
assert_not_contains "$repo/.agents/stack.md" "HARNESS_TEST_MARKER"
assert_absent "$repo/AGENTS.md.new"
assert_equals "$(installed_skills "$repo")" "$EXPECTED_SKILLS" "installed skills after re-run"

scenario "existing AGENTS.md is kept on first install"
repo="$(new_repo own-agents)"
echo "our own rules" > "$repo/AGENTS.md"
run_install "$repo"
assert_status 0
assert_contains "$repo/AGENTS.md" "our own rules"
assert_file "$repo/AGENTS.md.new"
run_install "$repo"
assert_contains "$repo/AGENTS.md" "our own rules"
rm "$repo/AGENTS.md.new"
run_install "$repo"
assert_not_contains "$repo/AGENTS.md" "our own rules"
assert_absent "$repo/AGENTS.md.new"

scenario "retired skills are removed on update"
repo="$(new_repo retired)"
mkdir -p "$repo/.agents/skills" "$repo/.claude/skills"
for skill in $RETIRED_SKILLS; do
  mkdir -p "$repo/.agents/skills/$skill"
  echo "old" > "$repo/.agents/skills/$skill/SKILL.md"
  ln -s "../../.agents/skills/$skill" "$repo/.claude/skills/$skill"
done
run_install "$repo"
assert_status 0
for skill in $RETIRED_SKILLS; do
  assert_absent "$repo/.agents/skills/$skill"
  assert_absent "$repo/.claude/skills/$skill"
done
assert_equals "$(installed_skills "$repo")" "$EXPECTED_SKILLS" "installed skills after retiring"

scenario "a team skill and a real directory in .claude/skills survive"
repo="$(new_repo team-skill)"
mkdir -p "$repo/.agents/skills/web-app-navigation" "$repo/.claude/skills/review"
echo "map" > "$repo/.agents/skills/web-app-navigation/SKILL.md"
echo "ours" > "$repo/.claude/skills/review/SKILL.md"
run_install "$repo"
assert_status 0
assert_contains "$repo/.agents/skills/web-app-navigation/SKILL.md" "map"
[ -L "$repo/.claude/skills/web-app-navigation" ] || fail "web-app-navigation is not linked"
[ ! -L "$repo/.claude/skills/review" ] || fail ".claude/skills/review was replaced by a link"
assert_contains "$repo/.claude/skills/review/SKILL.md" "ours"
assert_output_contains ".claude/skills/review is a real directory"

scenario "gitlab-project from origin"
for remote in "git@gitlab.com:group/project.git" "https://gitlab.com/group/subgroup/project.git"; do
  repo="$(new_repo "gitlab-$RANDOM")"
  git -C "$repo" init -q
  git -C "$repo" remote add origin "$remote"
  run_install "$repo"
  expected="${remote%.git}"
  expected="${expected#git@gitlab.com:}"
  expected="${expected#https://gitlab.com/}"
  assert_contains "$repo/.agents/project.md" "gitlab-project: $expected"
done

scenario "gitlab-project stays TODO for another forge"
repo="$(new_repo github)"
git -C "$repo" init -q
git -C "$repo" remote add origin "git@github.com:group/project.git"
run_install "$repo"
assert_contains "$repo/.agents/project.md" "gitlab-project: TODO"

scenario "a filled gitlab-project is left alone"
repo="$(new_repo gitlab-filled)"
git -C "$repo" init -q
git -C "$repo" remote add origin "git@gitlab.com:group/other.git"
mkdir -p "$repo/.agents"
sed 's/^gitlab-project: TODO$/gitlab-project: team\/chosen/' "$HARNESS/template/.agents/project.md" > "$repo/.agents/project.md"
run_install "$repo"
assert_contains "$repo/.agents/project.md" "gitlab-project: team/chosen"

scenario "CLAUDE.md gets the import once"
repo="$(new_repo claude-root)"
printf '# Team rules\nUse pnpm.\n' > "$repo/CLAUDE.md"
run_install "$repo"
assert_equals "$(head -1 "$repo/CLAUDE.md")" "@AGENTS.md" "first line of CLAUDE.md"
assert_contains "$repo/CLAUDE.md" "Use pnpm."
run_install "$repo"
assert_equals "$(grep -c '^@AGENTS.md$' "$repo/CLAUDE.md")" "1" "imports in CLAUDE.md after re-run"

scenario ".claude/CLAUDE.md imports with a relative path"
repo="$(new_repo claude-dir)"
mkdir -p "$repo/.claude"
echo "Team rules" > "$repo/.claude/CLAUDE.md"
run_install "$repo"
assert_equals "$(head -1 "$repo/.claude/CLAUDE.md")" "@../AGENTS.md" "first line of .claude/CLAUDE.md"
assert_file "$repo/.claude/../AGENTS.md"

scenario "a CLAUDE.md that already imports is not touched"
repo="$(new_repo claude-imported)"
echo "Read @./AGENTS.md first." > "$repo/CLAUDE.md"
run_install "$repo"
assert_equals "$(cat "$repo/CLAUDE.md")" "Read @./AGENTS.md first." "CLAUDE.md content"

scenario "a CLAUDE.md that links elsewhere is not written through"
repo="$(new_repo claude-link)"
echo "shared" > "$repo/shared.md"
ln -s shared.md "$repo/CLAUDE.md"
run_install "$repo"
assert_equals "$(cat "$repo/shared.md")" "shared" "linked file content"
assert_output_contains "CLAUDE.md is a link to another file"

scenario "CLAUDE.local.md alone gets a warning, not an edit"
repo="$(new_repo claude-local)"
echo "personal" > "$repo/CLAUDE.local.md"
run_install "$repo"
assert_equals "$(cat "$repo/CLAUDE.local.md")" "personal" "CLAUDE.local.md content"
assert_output_contains "CLAUDE.local.md stops Claude Code from reading AGENTS.md"

scenario "a vendor skill outside VENDOR_SKILLS is not installed"
copy="$WORK/harness-copy"
cp -R "$HARNESS" "$copy"
rm -rf "$copy/.git"
mkdir -p "$copy/vendor/superpowers/skills/new-upstream-skill"
echo "new" > "$copy/vendor/superpowers/skills/new-upstream-skill/SKILL.md"
repo="$(new_repo new-vendor-skill)"
OUTPUT="$("$copy/install.sh" "$repo" </dev/null 2>&1)"
assert_absent "$repo/.agents/skills/new-upstream-skill"
assert_absent "$repo/.claude/skills/new-upstream-skill"

scenario "refuses to install into the harness itself"
run_install "$HARNESS"
assert_status 1
assert_output_contains "refusing to install into the harness repo itself"

scenario "the printed undo command restores the previous state"
repo="$(new_repo undo)"
echo "our own rules" > "$repo/AGENTS.md"
echo "team claude" > "$repo/CLAUDE.md"
run_install "$repo"
undo="$(undo_command)"
[ -n "$undo" ] || fail "no undo command printed"
eval "$undo"
assert_equals "$(cat "$repo/AGENTS.md")" "our own rules" "AGENTS.md after undo"
assert_equals "$(cat "$repo/CLAUDE.md")" "team claude" "CLAUDE.md after undo"
assert_absent "$repo/AGENTS.md.new"
assert_absent "$repo/.agents"

echo
if [ "$FAILURES" -eq 0 ]; then
  echo "install.sh: all scenarios passed"
  exit 0
fi
echo "install.sh: $FAILURES check(s) failed"
exit 1
