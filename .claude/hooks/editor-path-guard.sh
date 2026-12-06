#!/usr/bin/env bash
# PreToolUse hook (matcher: Write|Edit) for site-editor.
# site-editor may only write site sources and its own report. Deploy config (amplify.yml),
# dependency files (package*.json), the harness itself (.claude/) and docs are out of scope,
# because changing them alters builds or production behaviour and needs the leader's/user's call.
# Paths are resolved with realpath so `src/../amplify.yml` or symlinks cannot escape. Fails closed.
python3 -c '
import json, os, sys
try:
    path = json.load(sys.stdin).get("tool_input", {}).get("file_path", "")
except Exception:
    path = ""
root = os.path.realpath(os.environ.get("CLAUDE_PROJECT_DIR", os.getcwd()))
if not path:
    sys.exit("Blocked: no file_path given")
target = os.path.realpath(path if os.path.isabs(path) else os.path.join(root, path))
allowed = [os.path.join(root, d) for d in ("src", "public", "_workspace")]
if any(target == a or target.startswith(a + os.sep) for a in allowed):
    sys.exit(0)
sys.exit("Blocked: site-editor may only write under src/, public/ or _workspace/ (got: " + target + "). "
         "Report the needed change to the leader instead.")
' || exit 2
