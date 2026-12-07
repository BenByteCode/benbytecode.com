#!/usr/bin/env bash
# PreToolUse hook (matcher: Bash) for site-verifier.
# The verifier needs Bash only to build, search build output and read git state. Bash could
# otherwise rewrite sources (sed -i, redirection, git checkout) and the verifier would silently
# "fix" what it should report. Only the commands below pass; unquoted chaining, pipes and
# redirection are rejected (quoted regex like 'a|b' is fine). Fails closed.
# grep is allowed because some runtimes have no Grep tool, and grep cannot write files.
# file is allowed to check image format and size; -C/--compile (writes a magic file) is denied.
python3 -c '
import json, re, shlex, sys
try:
    cmd = json.load(sys.stdin).get("tool_input", {}).get("command", "").strip()
except Exception:
    cmd = ""
def deny(msg):
    sys.exit("Blocked (site-verifier): " + msg + " (got: " + cmd + ")")
if re.search(r"`|\$\(", cmd):
    deny("command substitution is not allowed")
try:
    lex = shlex.shlex(cmd, posix=True, punctuation_chars=True)
    lex.whitespace_split = True
    if any(re.fullmatch(r"[;&|<>()]+", t) for t in lex):
        deny("chaining, pipes and redirection are not allowed. Run each command on its own and read its output directly.")
    argv = shlex.split(cmd)
except ValueError:
    deny("could not parse command")
if not argv:
    deny("empty command")
prog, args = argv[0], argv[1:]
if argv == ["npm", "run", "build"]:
    sys.exit(0)
if prog in ("grep", "ls"):
    sys.exit(0)
if prog == "file":
    if any(a in ("-C", "--compile") or a.startswith(("-m", "--magic-file")) for a in args):
        deny("file -C/-m is not allowed")
    sys.exit(0)
if prog == "git" and args and args[0] in ("status", "diff", "log"):
    if any(a.startswith(("--output", "--ext-diff", "--textconv")) for a in args):
        deny("git output/external-diff options are not allowed")
    sys.exit(0)
deny("allowed: npm run build, grep, ls, file, git status/diff/log. Commands already run from the repo root: drop git -C, npm --prefix and cd.")
' || exit 2
