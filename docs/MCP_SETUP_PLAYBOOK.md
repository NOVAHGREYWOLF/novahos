# Playbook: connect an MCP server, with secrets from KeePass

For NovahOS (the local AI) or any agent. Read this before touching an MCP config.

## Rules (do not skip)
1. **Approve first.** NovahOS only talks to servers approved in `MCPBoundary` (`novahos/mcp.py`). Add the
   server with `approve_server(MCPServer(name, LOCAL|CLOUD))`. A CLOUD server never gets Tier 1 (PRIVATE) data.
2. **Secrets live only in KeePass.** Never put a token, password or API key in a config file, a command line,
   a commit, a log or a chat message. Never print a secret, even to check it.
3. **Do not log in for the owner.** OAuth sign-ins (GitHub, Slack, Notion, Linear and similar) need the owner in
   a browser. Stop and ask. Do not ask for, store or relay codes.
4. **One change at a time, and tell the owner what you changed.**

## Where secrets are
- Database: set `KP_DB` to the `.kdbx` path. Entries go under a group `MCP/`, one per server (`MCP/github`).
- Unlock for unattended use with a key file (`KP_KEYFILE`, a key-file-only database). Otherwise `KP_PW_CMD` is a
  command that prints the password (for example one that reads a root-only file). Ask the owner which is set up.
- Read one value, quietly: `keepassxc-cli show -q -s -a Password "$KP_DB" MCP/github --key-file "$KP_KEYFILE" --no-password`
  Only a launcher should do this. You never need to see the value.

## Steps
1. List what is wired: `claude mcp list`. If the server is already there, run `claude mcp get <name>` and stop.
2. Find the entry: `keepassxc-cli ls "$KP_DB" MCP/ ...` (same unlock options). No entry? Ask the owner to add it. Do not invent one.
3. **Stdio server needing an env secret.** Register the launcher, not the secret:
   ```
   claude mcp add --scope user github -- \
     scripts/mcp_kp_launch.sh "MCP/github" GITHUB_TOKEN -- npx -y @modelcontextprotocol/server-github
   ```
   `KP_DB` and the unlock variable must be in the environment the client starts with.
4. **HTTP server with a bearer token.** Put the token in an env var and reference it in `.mcp.json` as
   `"Authorization": "Bearer ${MCP_GITHUB_TOKEN}"`. Start the client through the launcher so the variable exists.
5. **Check:** `claude mcp list` shows the server connected. If it says `Connection closed`, run the server command
   by hand (without the secret in view) and read its error. `ENDPOINT_NOT_FOUND` means the URL is wrong.
6. Register it in NovahOS with `approve_server`, then run one harmless read call and confirm it appears in the audit trail.

## Troubleshooting
| Symptom | Likely cause |
|---|---|
| `keepassxc-cli is not installed` | `sudo apt install keepassxc` (needs the owner). |
| `no unlock method` | `KP_KEYFILE` and `KP_PW_CMD` both unset. |
| `Connection closed` | The server command crashed at start: bad package, missing runtime, or empty secret. |
| Browser sign-in required | Rule 3. Stop and ask. |
