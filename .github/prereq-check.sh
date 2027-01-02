# Usage: prereq-check.sh <python version>
# Installs the prerequisites with --all, builds Python and prints the versions and which modules are missing.
set -e
cd "$(dirname "$0")/.."
export PYENV_ROOT="$PWD"
export PATH="$PWD/bin:$PATH"
sw_vers
uname -m
pyenv install-prerequisites --all
pyenv install "$1"
"$(pyenv prefix "$1")/bin/python" - <<'EOF'
import importlib, sys
names = "ssl sqlite3 readline curses lzma bz2 ctypes zlib tkinter dbm.gnu _decimal".split()
if sys.version_info >= (3, 14):
    names.append("compression.zstd")
missing = []
for name in names:
    try:
        importlib.import_module(name)
    except ImportError:
        missing.append(name)
print("Python", sys.version.split()[0])
if "ssl" not in missing:
    import ssl
    print(ssl.OPENSSL_VERSION)
if "tkinter" not in missing:
    import tkinter
    print("Tk", tkinter.TkVersion)
    if tkinter.TkVersion >= 9:
        missing.append("Tk 8")
print("checked:", *names)
print("missing:", *(missing or ["nothing"]))
sys.exit(bool(missing))
EOF
