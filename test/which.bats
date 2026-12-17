#!/usr/bin/env bats

load test_helper

setup() {
  export PYENV_ROOT="${TMP}/pyenv"
}

create_m_venv() {
  setup_version "3.5.1"
  setup_m_venv "3.5.1/envs/venv"
  cat > "${PYENV_ROOT}/versions/3.5.1/envs/venv/pyvenv.cfg" <<EOS
home = ${PYENV_ROOT}/versions/3.5.1/bin
include-system-site-packages = $1
version = 3.5.1
EOS
  stub pyenv-version-name "echo 3.5.1/envs/venv"
}

# Source the hook the way `pyenv-which' does when it has not found the command:
# it looks in "system" last, and that leaves PYENV_COMMAND_PATH empty
run_which_hook() {
  PYENV_COMMAND="$2" PYENV_COMMAND_PATH="" run bash -eo pipefail -c \
    'source "$1"; echo "$PYENV_COMMAND_PATH"' - "${BATS_TEST_DIRNAME}/../etc/pyenv.d/which/$1.bash"
}

@test "system-site-packages hook: finds an executable of the source version" {
  create_m_venv true
  create_executable "3.5.1" "pycodestyle"

  run_which_hook system-site-packages pycodestyle

  assert_success "${PYENV_ROOT}/versions/3.5.1/bin/pycodestyle"
  unstub pyenv-version-name
}

@test "system-site-packages hook: finds nothing if the source version has no such executable" {
  create_m_venv true

  run_which_hook system-site-packages pycodestyle

  assert_success ""
  unstub pyenv-version-name
}

@test "system-site-packages hook: ignores the source version without --system-site-packages" {
  create_m_venv false
  create_executable "3.5.1" "pycodestyle"

  run_which_hook system-site-packages pycodestyle

  assert_success ""
  unstub pyenv-version-name
}

@test "python-config hook: finds python-config of the source version" {
  create_m_venv false
  create_executable "3.5.1" "python3.5-config"

  run_which_hook python-config python3.5-config

  assert_success "${PYENV_ROOT}/versions/3.5.1/bin/python3.5-config"
  unstub pyenv-version-name
}
