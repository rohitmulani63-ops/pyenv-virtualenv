# Usage: prereq-check.sh <python version> [--all]
set -e
cd "$(dirname "$0")/.."
export PYENV_ROOT="$PWD"
export PATH="$PWD/bin:$PATH"
if [ -r /etc/os-release ]; then grep PRETTY_NAME /etc/os-release; else sw_vers; fi
id
pyenv install-prerequisites $2
pyenv install "$1" || { cat "${TMPDIR:-/tmp}"/python-build*.log | tail -60; exit 1; }
python="$(pyenv prefix "$1")/bin/python"
OPTIONAL="$2" "$python" - <<'EOF'
import importlib, os, sys
names = "ssl sqlite3 readline curses lzma bz2 ctypes zlib tkinter _uuid".split()
if os.environ["OPTIONAL"]:
    names += ["dbm.gnu", "_decimal"]
if sys.version_info >= (3, 14):
    names.append("compression.zstd")
missing = []
for name in names:
    try:
        importlib.import_module(name)
    except ImportError as error:
        missing.append(f"{name}: {error}")
import ssl
print(sys.version, ssl.OPENSSL_VERSION)
try:
    import tkinter
    print("Tk", tkinter.TkVersion)
    if tkinter.TkVersion >= 9:
        missing.append("Tk 8")
except ImportError:
    pass
print("checked:", names)
import subprocess
tool = ["otool", "-L"] if sys.platform == "darwin" else ["ldd"]
for name in "_ssl readline _tkinter _dbm _gdbm _decimal _lzma _zstd _sqlite3".split():
    try:
        path = importlib.import_module(name).__file__
    except (ImportError, AttributeError):
        continue
    print(subprocess.run([*tool, path], capture_output=True, text=True).stdout)
print("missing:", missing or "nothing")
sys.exit(bool(missing))
EOF
