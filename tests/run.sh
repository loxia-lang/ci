#!/bin/sh
# End-to-end tests for the shared checks. Requires uv and git.
set -u

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
CHECKS=$ROOT/checks
LOXIA_CMD=${LOXIA_CMD:-uvx --from loxia==1.3.0 loxia run}

total=0
failures=0

loxia() {
  $LOXIA_CMD "$@"
}

fail() {
  failures=$((failures + 1))
  printf 'FAIL: %s\n' "$1" >&2
}

# expect <exit> <needle> <command...>
expect() {
  want=$1
  needle=$2
  shift 2

  total=$((total + 1))
  if output=$("$@" 2>&1); then
    code=0
  else
    code=$?
  fi

  if [ "$code" -ne "$want" ]; then
    fail "$total: exit $code, want $want: $* (output: $output)"
    return 0
  fi
  if [ -n "$needle" ] && ! printf '%s' "$output" | grep -Fq -- "$needle"; then
    fail "$total: missing '$needle': $* (output: $output)"
    return 0
  fi
  printf 'ok %s\n' "$total"
}

# --- pr_title ---------------------------------------------------------------

expect 0 "" loxia "$CHECKS/pr_title.lx" "feat(ci): add shared checks"
expect 0 "" loxia "$CHECKS/pr_title.lx" "fix!: drop the old header"
expect 0 "" loxia "$CHECKS/pr_title.lx" "revert: feat(ci): add shared checks"
expect 1 "expected '<type>(<scope>): <subject>'" loxia "$CHECKS/pr_title.lx" "add shared checks"
expect 1 "subject must not end with a period" loxia "$CHECKS/pr_title.lx" "docs: end with a period."
expect 1 "unknown type 'wat'" loxia "$CHECKS/pr_title.lx" "wat: nope"
expect 1 "expected '<type>(<scope>): <subject>'" loxia "$CHECKS/pr_title.lx" "feat(Backend): nope"

PR_TITLE="ci(deps): bump actions"
export PR_TITLE
expect 0 "" loxia "$CHECKS/pr_title.lx"
unset PR_TITLE

# --- commit_msg -------------------------------------------------------------

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

printf '# comment\nfeat(cli): add a flag\n' > "$tmp/good"
printf 'add a flag\n' > "$tmp/bad"
printf 'fix(scope): ok\n' > "$tmp/also-good"

expect 0 "" loxia "$CHECKS/commit_msg.lx" "$tmp/good"
expect 0 "" loxia "$CHECKS/commit_msg.lx" "$tmp/also-good"
expect 1 "expected '<type>(<scope>): <subject>'" loxia "$CHECKS/commit_msg.lx" "$tmp/bad"
expect 2 "usage: commit_msg.lx" loxia "$CHECKS/commit_msg.lx"
expect 2 "cannot read" loxia "$CHECKS/commit_msg.lx" "$tmp/missing"

# --- dco --------------------------------------------------------------------

repo=$tmp/repo
git init -q "$repo"
git -C "$repo" config user.name "Test"
git -C "$repo" config user.email "test@example.com"
git -C "$repo" config commit.gpgsign false

printf 'a\n' > "$repo/a.txt"
git -C "$repo" add a.txt
git -C "$repo" commit -q -s -m "feat: signed one"

printf 'b\n' > "$repo/b.txt"
git -C "$repo" add b.txt
git -C "$repo" commit -q -m "fix: unsigned one"

printf 'c\n' > "$repo/c.txt"
git -C "$repo" add c.txt
git -C "$repo" commit -q -s -m "docs: signed two"

base=$(git -C "$repo" rev-list --max-parents=0 HEAD)
head=$(git -C "$repo" rev-parse HEAD)
unsigned=$(git -C "$repo" rev-parse HEAD~1)

here=$(pwd)
cd "$repo"
expect 1 "commits without Signed-off-by" loxia "$CHECKS/dco.lx" "$base" "$head"
expect 0 "" loxia "$CHECKS/dco.lx" "$unsigned" "$head"
expect 2 "BASE_SHA" loxia "$CHECKS/dco.lx"
cd "$here"

# --- result -----------------------------------------------------------------

if [ "$failures" -ne 0 ]; then
  printf '\n%s of %s failed\n' "$failures" "$total" >&2
  exit 1
fi
printf '\nall %s checks passed\n' "$total"
