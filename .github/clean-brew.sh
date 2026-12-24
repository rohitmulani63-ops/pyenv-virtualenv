# Uninstall the formulae that come with the runner image, so that the command has to install all of them.
set -e
export HOMEBREW_NO_AUTOREMOVE=1
packages=()
for formula in openssl@3 openssl openssl@4 readline sqlite3 xz tcl-tk@8 tcl-tk libb2 zstd zlib pkgconfig gdbm mpdecimal; do
  if brew list --versions "$formula"; then packages+=("$formula"); fi
done
echo "installed before: ${packages[*]}"
for formula in "${packages[@]}"; do
  if brew list --versions "$formula" >/dev/null; then brew uninstall --force --ignore-dependencies "$formula"; fi
done
