# Usage: cases.sh new|old
# Runs install-prerequisites.bats and prints only the name and the status of each test.
# Each named case has to be there exactly once with the wanted status, a skipped one doesn't count.
set -e
if [ "$1" = old ]; then
  git checkout HEAD~2 -- plugins/python-build/bin/pyenv-install-prerequisites
  wanted="not ok"
else
  wanted="ok"
fi
out="$RUNNER_TEMP/$1.tap"
(cd plugins/python-build && "$GITHUB_WORKSPACE/bats/bin/bats" --tap test/install-prerequisites.bats >"$out") || true
grep -E '^(not )?ok ' "$out" | sed -E 's/^(not ok|ok) [0-9]+ /\1|/' >"$out.cases"
cat "$out.cases"

bad=0
check() {
  if [ "$(grep -cxF "$1|$2" "$out.cases")" != 1 ] || [ "$(grep -cF "|$2" "$out.cases")" != 1 ]; then
    echo "WRONG: wanted $1: $2"
    bad=1
  fi
}
check "$wanted" "installs with Homebrew in MacOS"
check "$wanted" "installs optional prerequisites with --all in MacOS"
check "ok" "fails in other systems with Homebrew"

# Every other test has to pass on both, and all tests of the plan have to be there.
count=2
[ "$1" = old ] || count=0
if [ "$(grep -c '^not ok|' "$out.cases")" != "$count" ]; then
  echo "WRONG: wanted $count failed tests"
  bad=1
fi
plan="$(sed -n 's/^1\.\.//p' "$out")"
if [ "$(grep -c . "$out.cases")" != "$plan" ]; then
  echo "WRONG: the plan has $plan tests"
  bad=1
fi
if grep -q '# skip' "$out.cases"; then
  echo "WRONG: a test was skipped"
  bad=1
fi
[ "$bad" = 0 ] && echo "$1 code: as expected"
exit "$bad"
