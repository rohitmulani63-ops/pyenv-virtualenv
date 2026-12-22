#!/usr/bin/env bash
# Fork-only reproduction of pyenv-virtualenv#531.
# $1 = sync: 3.12.3 comes from Homebrew's `brew pyenv-sync`
# $1 = real: 3.12.3 is built by `pyenv install`
set -u
scenario=$1
want=3.12.3
export PYENV_ROOT="$HOME/.pyenv"
unset PYENV_VERSION VIRTUAL_ENV
export HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1

# Homebrew is installed but not on PATH on the Ubuntu runners.
command -v brew >/dev/null || eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"

note() { echo "$*"; echo "$*" >> "$GITHUB_STEP_SUMMARY"; }

mkdir -p "$PYENV_ROOT"
cp -R "$GITHUB_WORKSPACE/pyenv/." "$PYENV_ROOT/"
mkdir -p "$PYENV_ROOT/plugins/pyenv-virtualenv"
cp -R "$GITHUB_WORKSPACE/venv/." "$PYENV_ROOT/plugins/pyenv-virtualenv/"

brew install python@3.14 || echo "brew install python@3.14 returned $?"
[ "$scenario" != sync ] || brew install python@3.12 || echo "brew install python@3.12 returned $?"

system_dir="$(brew --prefix python@3.14)/libexec/bin"
"$system_dir/python" -V || { echo "SETUP FAILED: no Homebrew python 3.14"; exit 1; }
export PATH="$PYENV_ROOT/shims:$PYENV_ROOT/bin:$system_dir:$PATH"
pyenv global system

if [ "$scenario" = sync ]; then
  brew pyenv-sync || { echo "SETUP FAILED: pyenv-sync"; exit 1; }
else
  pyenv install "$want" || { echo "SETUP FAILED: pyenv install"; exit 1; }
fi
pyenv rehash
[ -d "$PYENV_ROOT/versions/$want" ] || { echo "SETUP FAILED: no versions/$want"; exit 1; }

note "### $scenario: $(pyenv --version), $(pyenv virtualenv --version)"
ls -ld "$PYENV_ROOT/versions/$want"
ls -l "$PYENV_ROOT/versions/$want/bin"

n=0
attempt() {
  n=$((n + 1))
  local env="repro$n" dir out status
  dir="$PYENV_ROOT/versions/$want/envs/$env"
  echo "::group::$1"
  echo "versions/$want/bin/python exists: $([ -e "$PYENV_ROOT/versions/$want/bin/python" ] && echo yes || echo no)"
  echo "python on PATH: $(command -v python || echo none)"
  echo "PYENV_VERSION=$want pyenv which python: $(PYENV_VERSION=$want pyenv which python 2>&1)"
  pyenv virtualenv "$want" "$env"
  status=$?
  if [ -e "$dir/bin/python" ]; then
    out="$("$dir/bin/python" -V 2>&1)"
    ls -l "$dir/bin"
    cat "$dir/pyvenv.cfg"
    pyenv virtualenvs
  else
    out="no environment created"
  fi
  echo "::endgroup::"
  note "- RESULT $scenario / $1: asked for $want, exit $status, got: $out"
}

attempt "as installed"

if [ "$scenario" = real ]; then
  # Artificial: shows whether the missing bin/python alone is enough.
  mv "$PYENV_ROOT/versions/$want/bin/python" "$PYENV_ROOT/versions/$want/bin/python.hidden"
  pyenv rehash
  attempt "bin/python removed by hand"
fi

# Same again with no other python on PATH (macOS only: on Ubuntu this would drop /usr/bin).
[ "$(uname)" = Darwin ] || exit 0
clean=
IFS=: read -r -a dirs <<< "$PATH"
for d in "${dirs[@]}"; do
  if [ "$d" != "$PYENV_ROOT/shims" ] && [ -x "$d/python" ]; then continue; fi
  clean="${clean:+$clean:}$d"
done
PATH="$clean"
hash -r
attempt "bin/python missing, no python on PATH"
