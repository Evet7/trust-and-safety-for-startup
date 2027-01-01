#!/usr/bin/env bash
# PreToolUse hook for Write and Edit in this repo. Same checks as the pre
# commit hook, but before the text reaches disk: deny list terms (company
# data) and anything that looks like a secret. Exit 2 blocks the edit.
# Without a local deny list, only the secret check runs.
# Checks the file path and the new text only, so an edit that removes a
# blocked term is allowed. If the input can't be parsed, checks all of it.
set -u
input=$(cat)
if parsed=$(printf '%s' "$input" | jq -er '.tool_input | [.file_path, .content, .new_string, (.edits[]?.new_string)] | map(select(. != null)) | if length > 0 then join("\n") else error("no fields") end' 2>/dev/null); then
  input=$parsed
fi

denylist="${HOME}/.config/agent-team-skills/denylist.txt"
if [[ -f "$denylist" ]]; then
  while IFS= read -r term; do
    [[ -z "$term" || "$term" == \#* ]] && continue
    if printf '%s' "$input" | grep -qiE -- "$term"; then
      echo "Blocked by the data guard: a deny list term is in this edit or its file path. Replace it with a placeholder like <platform> or <vendor>." >&2
      exit 2
    fi
  done < "$denylist"
fi

secret_pattern="(sk""-ant-|lin""_api_|gh""p_|AK""IA[0-9A-Z]{16}|-----BEG""IN [A-Z ]*PRIVATE KEY)"
if printf '%s' "$input" | grep -qE -- "$secret_pattern"; then
  echo "Blocked by the data guard: this edit contains something that looks like a secret." >&2
  exit 2
fi
exit 0
