#!/usr/bin/env bash
# PreToolUse hook (matcher: mcp__aws-mcp__aws___run_script) for deploy-ops.
# deploy-ops may read AWS state but never mutate it (no StartJob, UpdateApp, DeleteBranch...).
# The script is accepted only if every operation_name is a string literal starting with
# Get/List/Describe; dynamic names or any other call are rejected. Fails closed.
python3 -c '
import json, re, sys
try:
    code = json.load(sys.stdin).get("tool_input", {}).get("code", "")
except Exception:
    code = ""
mentions = len(re.findall(r"operation_name", code))
literals = re.findall(r"operation_name\s*=\s*[\"\x27]([A-Za-z]+)[\"\x27]", code)
if mentions == 0:
    sys.exit("Blocked: run_script for deploy-ops must call call_boto3 with a literal operation_name")
if len(literals) != mentions:
    sys.exit("Blocked: every operation_name must be a string literal (no variables) so it can be checked as read-only")
bad = [op for op in literals if not re.match(r"(Get|List|Describe)", op)]
if bad:
    sys.exit("Blocked: deploy-ops is read-only; disallowed AWS operations: " + ", ".join(bad))
if re.search(r"\b(import\s+aws_mcp|aws_mcp\.)", code):
    sys.exit("Blocked: aws_mcp helper modules are not allowed for deploy-ops; use call_boto3 Get/List/Describe only")
sys.exit(0)
' || exit 2
