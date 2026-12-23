set -e
cd "$(dirname "$0")/.."
export PYENV_ROOT="$PWD"
export PATH="$PWD/bin:$PATH"
if [ -r /etc/os-release ]; then grep PRETTY_NAME /etc/os-release; else sw_vers; fi
pyenv install-prerequisites --all
pyenv install "$1" || { cat "${TMPDIR:-/tmp}"/python-build*.log | tail -60; exit 1; }
python="$(pyenv prefix "$1")/bin/python"
"$python" - <<'EOF'
import importlib, sys
names = "ssl sqlite3 readline curses lzma bz2 ctypes zlib tkinter _uuid dbm.gnu _decimal".split()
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
print("missing:", missing or "nothing")
sys.exit(bool(missing))
EOF
