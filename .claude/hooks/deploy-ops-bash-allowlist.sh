#!/usr/bin/env bash
# PreToolUse hook (matcher: Bash) for deploy-ops.
# deploy-ops observes deployments; it must never change them. Allowed:
#   - curl HEAD/GET against this site's own hosts only (incl. PR previews pr-<N>.<app>.amplifyapp.com) (no -d/-X/-T/-o <file>: no writes, no exfiltration)
#   - dig against this site's domains
#   - read-only `aws amplify get-*/list-*` for app d3398yk51xv8lb (fallback when the AWS MCP is unavailable)
#   - git log/status/rev-parse/ls-remote to map commits to builds
#   - sleep N (N <= 20) on its own, to pace re-checks of a running build (the Claude Code runtime itself blocks longer standalone sleeps)
#   - gh pr checks <number>: read-only Amplify preview status when AWS is unavailable
# Chaining, pipes and redirection are rejected. Fails closed.
python3 -c '
import json, re, shlex, sys
try:
    cmd = json.load(sys.stdin).get("tool_input", {}).get("command", "").strip()
except Exception:
    cmd = ""
def deny(msg):
    sys.exit("Blocked (deploy-ops): " + msg + " (got: " + cmd + ")")
# Command substitution runs even inside double quotes, so reject it anywhere.
if re.search(r"`|\$\(", cmd):
    deny("command substitution is not allowed")
# Unquoted shell operators (; | & < > ( )) become their own tokens; quoted ones (e.g. curl -w "a -> b") do not.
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

HOST = r"https?://((www\.)?benbytecode\.com|(main|dev|test|pr-[0-9]+)\.d3398yk51xv8lb\.amplifyapp\.com)(/[^\s]*)?"
prog = argv[0]

if prog == "curl":
    i, urls = 1, 0
    flag_ok = re.compile(r"-[sSILk]+|--head|--silent|--show-error|--location|--compressed")
    while i < len(argv):
        a = argv[i]
        if flag_ok.fullmatch(a):
            i += 1
        elif a in ("-o", "--output"):
            if i + 1 >= len(argv) or argv[i + 1] != "/dev/null":
                deny("curl -o is only allowed to /dev/null")
            i += 2
        elif a in ("-w", "--write-out", "-m", "--max-time", "-A", "--user-agent"):
            i += 2
        elif a in ("-H", "--header"):
            if i + 1 >= len(argv) or not re.fullmatch(r"(Cache-Control|Pragma|Accept[\w-]*): [\w ,=./*;-]+", argv[i + 1]):
                deny("only cache/accept request headers are allowed")
            i += 2
        elif re.fullmatch(HOST, a):
            urls += 1; i += 1
        else:
            deny("curl option or URL not allowed: " + a)
    if urls == 0:
        deny("curl needs a benbytecode.com or this app amplifyapp.com URL")
    sys.exit(0)

if prog == "gh":
    if len(argv) == 4 and argv[1:3] == ["pr", "checks"] and re.fullmatch(r"[0-9]+", argv[3]):
        sys.exit(0)
    deny("only `gh pr checks <number>` is allowed")

if prog == "sleep":
    if len(argv) == 2 and re.fullmatch(r"[0-9]+", argv[1]) and 1 <= int(argv[1]) <= 20:
        sys.exit(0)
    deny("sleep is allowed only as `sleep N` with N between 1 and 20")

if prog == "dig":
    if all(re.fullmatch(r"\+\w+|A|AAAA|CNAME|NS|TXT|((www\.)?benbytecode\.com)", a) for a in argv[1:]):
        sys.exit(0)
    deny("dig is only allowed for benbytecode.com / www.benbytecode.com")

if prog == "aws":
    if len(argv) >= 3 and argv[1] == "amplify" and re.fullmatch(r"(get|list)-[a-z-]+", argv[2]):
        sys.exit(0)
    deny("only read-only `aws amplify get-*/list-*` is allowed")

if prog == "git":
    if len(argv) >= 2 and argv[1] in ("log", "status", "rev-parse", "ls-remote", "branch"):
        if any(a.startswith(("--output", "--ext-diff", "--textconv", "-d", "-D", "-m", "-M", "--delete", "--move", "--set-upstream", "-u")) for a in argv[2:]):
            deny("git write options are not allowed")
        sys.exit(0)
    deny("only git log/status/rev-parse/ls-remote/branch are allowed. Commands already run from the repo root: drop git -C, npm --prefix and cd.")

deny("command not in allowlist (curl, dig, aws amplify get-*/list-*, git log/status/rev-parse/ls-remote, gh pr checks <n>, sleep <=20). Commands already run from the repo root: drop git -C, npm --prefix and cd.")
' || exit 2
