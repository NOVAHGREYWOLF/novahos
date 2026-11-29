#!/usr/bin/env bash
# Start an MCP server with its secret pulled from KeePass at launch time.
#   mcp_kp_launch.sh <entry> <ENV_VAR> [--attr <attribute>] -- <server command...>
# Example (stdio server that wants GITHUB_TOKEN):
#   mcp_kp_launch.sh "MCP/github" GITHUB_TOKEN -- npx -y @modelcontextprotocol/server-github
# The secret goes only into the child's environment: never argv, never a file, never stdout.
# Needs: keepassxc-cli, and KP_DB (path to the .kdbx). Unlock with KP_KEYFILE (key-file-only DB, for
# unattended use) and/or a password piped in on stdin by the caller (KP_PW_CMD, a command that prints it).
set -euo pipefail
[ $# -ge 4 ] || { echo "usage: $0 <entry> <ENV_VAR> [--attr A] -- <command...>" >&2; exit 2; }
entry="$1"; var="$2"; shift 2
attr="Password"
if [ "${1:-}" = "--attr" ]; then attr="$2"; shift 2; fi
[ "${1:-}" = "--" ] || { echo "missing -- before the server command" >&2; exit 2; }
shift
: "${KP_DB:?set KP_DB to the .kdbx path}"
command -v keepassxc-cli >/dev/null || { echo "keepassxc-cli is not installed" >&2; exit 3; }
args=(show -q -s -a "$attr")
[ -n "${KP_KEYFILE:-}" ] && args+=(--key-file "$KP_KEYFILE" --no-password)
if [ -n "${KP_KEYFILE:-}" ]; then
  secret="$(keepassxc-cli "${args[@]}" "$KP_DB" "$entry")"
elif [ -n "${KP_PW_CMD:-}" ]; then
  secret="$(eval "$KP_PW_CMD" | keepassxc-cli "${args[@]}" "$KP_DB" "$entry")"
else
  echo "no unlock method: set KP_KEYFILE or KP_PW_CMD" >&2; exit 4
fi
[ -n "$secret" ] || { echo "entry '$entry' has an empty $attr" >&2; exit 5; }
export "$var=$secret"
exec "$@"
