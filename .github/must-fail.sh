# The new tests against the script from before the change: exactly the ones named in $@ have to fail.
set -e
git checkout "$BASE" -- plugins/python-build/bin/pyenv-install-prerequisites
cd plugins/python-build
"$BATS" --tap test/install-prerequisites.bats >out.tap || true
cat out.tap
grep '^not ok' out.tap | sed 's/^not ok [0-9]* //' >failed
printf '%s\n' "$@" >expected
diff expected failed
test "$(grep -c '^ok' out.tap)" -gt 0
echo "failed as expected"
