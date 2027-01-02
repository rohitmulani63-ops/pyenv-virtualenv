# Runs install-prerequisites in a terminal, with and without HOMEBREW_NO_ASK in the script.
# lz4 is a dependency of zstd that isn't in our list, so Homebrew has a reason to ask.
set -e
cd "$(dirname "$0")/.."
export PYENV_ROOT="$PWD"
export PATH="$PWD/bin:$PATH"
script=plugins/python-build/bin/pyenv-install-prerequisites
echo "HOMEBREW_NO_ASK on the runner: ${HOMEBREW_NO_ASK-not set}"
unset HOMEBREW_NO_ASK
bash .github/clean-brew.sh >/dev/null
if brew list --versions lz4; then brew uninstall --force --ignore-dependencies lz4 >/dev/null; fi

cp "$script" "$RUNNER_TEMP/new"
sed 's/HOMEBREW_NO_ASK=1 //' "$RUNNER_TEMP/new" >"$script"
if cmp -s "$script" "$RUNNER_TEMP/new"; then echo "WRONG: nothing to take out"; exit 1; fi
python3 .github/terminal.py asked
if brew list --versions zstd; then echo "WRONG: installed after the answer n"; exit 1; fi

cp "$RUNNER_TEMP/new" "$script"
git diff --exit-code -- "$script"
python3 .github/terminal.py "not asked"
brew list --versions zstd lz4 openssl@3 tcl-tk@8
echo "as expected"
