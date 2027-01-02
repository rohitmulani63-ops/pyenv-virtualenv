# Usage: terminal.py "asked"|"not asked"
# Runs the command in a pseudo-terminal, answers a question with n and prints only if there was one.
import os, pty, sys

tail = b""
asked = 0

def read(fd):
    global tail, asked
    data = os.read(fd, 1024)
    tail += data
    if b"[y/n]" in tail:
        asked += 1
        tail = b""
        os.write(fd, b"n\n")
    tail = tail[-16:]
    return b"" if not data else b"."

status = pty.spawn(["pyenv", "install-prerequisites"], read)
code = os.waitstatus_to_exitcode(status)
result = "asked" if asked else "not asked"
print(f"\n{result} ({asked}), exit code {code}")
if result != sys.argv[1] or (not asked and code != 0):
    sys.exit("WRONG: wanted " + sys.argv[1])
