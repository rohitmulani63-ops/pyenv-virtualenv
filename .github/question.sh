# Runs install-prerequisites in a terminal, with and without HOMEBREW_NO_ASK in the script.
# openssl@4 on the Intel image is outdated and needs a newer ca-certificates, which isn't in our list, so Homebrew has a reason to ask.
set -e
cd "$(dirname "$0")/.."
export PYENV_ROOT="$PWD"
export PATH="$PWD/bin:$PATH"
script=plugins/python-build/bin/pyenv-install-prerequisites
echo "HOMEBREW_NO_ASK on the runner: ${HOMEBREW_NO_ASK-not set}"
unset HOMEBREW_NO_ASK
if brew list --versions libb2; then echo "WRONG: libb2 is there before"; exit 1; fi

cp "$script" "$RUNNER_TEMP/new"
sed 's/HOMEBREW_NO_ASK=1 //' "$RUNNER_TEMP/new" >"$script"
if cmp -s "$script" "$RUNNER_TEMP/new"; then echo "WRONG: nothing to take out"; exit 1; fi
python3 .github/terminal.py asked
if brew list --versions libb2; then echo "WRONG: installed after the answer n"; exit 1; fi

cp "$RUNNER_TEMP/new" "$script"
git diff --exit-code -- "$script"
python3 .github/terminal.py "not asked"
brew list --versions libb2 zlib openssl@3 tcl-tk@8
echo "as expected"
