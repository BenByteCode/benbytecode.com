#!/usr/bin/env bash
# PreToolUse hook (matcher: Write|Edit) for site-editor.
# site-editor may only write site sources. Its report goes back as message text and the leader
# saves it under _workspace/, so _workspace/ is no longer writable here (retro 3). Deploy config (amplify.yml),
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
allowed = [os.path.join(root, d) for d in ("src", "public")]
if any(target == a or target.startswith(a + os.sep) for a in allowed):
    sys.exit(0)
sys.exit("Blocked: site-editor may only write under src/ or public/ (got: " + target + "). "
         "Put your report in your final message, and list any other needed change in the out-of-scope section of the report.")
' || exit 2
