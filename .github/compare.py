"""Fork-only: run add_rustpython.py from pyenv master and from PR 3702 on the same inputs."""
import hashlib
import http.server
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

TREES = {"master": Path(sys.argv[1]), "pr3702": Path(sys.argv[2])}
SCRIPTS = Path("plugins/python-build/scripts")
SHARE = Path("plugins/python-build/share/python-build")
A, B, C = "a" * 40, "b" * 40, "c" * 40


def tag(name, sha):
    return {"name": name, "commit": {"sha": sha}}


# name -> list of pages; a page is a list of tags or an HTTP status
CASES = {
    "nothing new": [[tag("0.6.0", A), tag("0.5.0", B)]],
    "new stable release": [[tag("0.7.0", C), tag("0.6.0", A), tag("0.5.0", B)]],
    "new release on page 2, 0.10.0 sorts last": [[tag("0.10.0", C), tag("0.6.0", A)], [tag("0.7.0", B)]],
    "prerelease, weekly and v-prefixed tags only": [[tag("0.7.0-rc.1", C), tag("0.7.0rc1", C), tag("0.7.0-alpha", C),
                                                    tag("2026-12-21-main-113", C), tag("v0.7.0", C), tag("0.7", C)]],
    "older than 0.5.0": [[tag("0.4.0", C)]],
    "same tag twice, same commit": [[tag("0.7.0", C)], [tag("0.7.0", C)]],
    "same tag twice, different commit": [[tag("0.7.0", C)], [tag("0.7.0", A)]],
    "short commit id": [[tag("0.7.0", "c" * 12)]],
    "commit id with shell text": [[tag("0.7.0", 'x" ; echo bad ; "')]],
    "tag without commit": [[{"name": "0.7.0"}]],
    "page 2 fails": [[tag("0.7.0", C)], 500],
    "rate limited": [403],
    "empty list": [[]],
}
current = []


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        number = int(self.path.split("/p")[1].split("?")[0])
        content = current[0][number]
        self.send_response(content if isinstance(content, int) else 200)
        if number + 1 < len(current[0]):
            self.send_header("Link", f'<{base}/p{number + 1}>; rel="next"')
        self.end_headers()
        self.wfile.write(json.dumps([] if isinstance(content, int) else content).encode())

    def log_message(self, *a):
        pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
base = f"http://127.0.0.1:{server.server_port}"
threading.Thread(target=server.serve_forever, daemon=True).start()


def blob(data):
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def run(tree, existing, url=None, args=(), python=sys.executable):
    """Returns exit status, stdout, last stderr line and the new files."""
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        (root / SCRIPTS).mkdir(parents=True)
        (root / SHARE).mkdir(parents=True)
        text = (tree / SCRIPTS / "add_rustpython.py").read_text()
        if url:
            real = "https://api.github.com/repos/RustPython/RustPython/tags"
            assert text.count(real) == 1
            text = text.replace(real, url)
        (root / SCRIPTS / "add_rustpython.py").write_text(text)
        for name in existing:
            shutil.copy(TREES["master"] / SHARE / name, root / SHARE / name)
        env = dict(os.environ)
        if url:
            env.pop("GITHUB_TOKEN", None)
        p = subprocess.run([python, "add_rustpython.py", *args], cwd=root / SCRIPTS, env=env,
                           capture_output=True, text=True, timeout=120)
        new = {f.name: f.read_bytes() for f in sorted((root / SHARE).iterdir()) if f.name not in existing}
        err = (p.stderr.strip().splitlines() or [""])[-1]
        return p.returncode, p.stdout.strip().replace(str(root), ""), err, new


HAVE = ["rustpython-0.5.0", "rustpython-0.6.0"]


def show(title, results):
    print(f"\n### {title}")
    for name, (status, out, err, new) in results.items():
        print(f"- {name}: exit {status}, stdout {out!r}, new files {list(new)}, last log line {err!r}")
    a, b = results["master"], results["pr3702"]
    print("  SAME exit and files" if (a[0], a[3]) == (b[0], b[3]) else "  DIFFERENT exit or files")


for title, pages in CASES.items():
    current[:] = [pages]
    results = {n: run(t, HAVE, f"{base}/p0") for n, t in TREES.items()}
    show("fake tags: " + title, results)
    for name, r in results.items():
        for f, data in r[3].items():
            print(f"  {name} {f}: {data.decode()!r}")

show("LIVE tags, up to date", {n: run(t, HAVE) for n, t in TREES.items()})
for missing in (["rustpython-0.6.0"], HAVE):
    results = {n: run(t, [h for h in HAVE if h not in missing]) for n, t in TREES.items()}
    show(f"LIVE tags, {' and '.join(missing)} missing", results)
    for name, r in results.items():
        for f, data in r[3].items():
            print(f"  {name} {f}: same bytes as the checked-in definition: {data == (TREES['master'] / SHARE / f).read_bytes()} ({blob(data)})")
show("LIVE tags, dry run with 0.6.0 missing", {n: run(t, HAVE[:1], args=["--dry-run"]) for n, t in TREES.items()})
show("python without the requests module", {n: run(t, HAVE[:1], python=sys.argv[3]) for n, t in TREES.items()})
