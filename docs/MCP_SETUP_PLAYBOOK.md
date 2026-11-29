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

## Owner decisions (2026-11-28, answered by the owner in the novah-vault check-in session)
- **Two databases.** NovahOS gets its own separate KeePass database, which it may unlock by itself (headless).
- **The owner's main database:** NovahOS may use it fully but never see the values, and **only after the owner has
  unlocked it**. NovahOS never unlocks the main database by itself. The human-unlock-only rule for it stands.
- ASK-1 = **B**: the login window is on, for the Surface only.
- ASK-2 = **A**: ordinary entries (not tagged bank, email or admin) fill when a model asks, with no human step.
  Sensitive entries still need Windows Hello.
- ASK-3 = **B**: the MCP server shares the app's unlocked session over a user-only named pipe (one unlock, not two).
- ASK-4: session idle limit **30 minutes**, with a quick way back in (for example KeePassXC Quick Unlock / Hello).
  The owner did not restate the 1-hour hard cap; confirm it before changing it.
- ASK-5 = **A**: keep both protections (screen ignores input while Claude drives it; cancelled Hello counts toward cooldown).
- "Passwords will be in the past" means: existing passwords are rotated out once NovahOS owns the logins.

What is known so far (secondhand, from ROUTER #146/#147 handoff notes, not verified on a machine):
- KeePassXC 2.8.0 is on the Surface. `keepassxc-cli` is not installed on novah-vault (VM 103) as of 2026-11-28.
- A weekly KeePass backup runs Sundays 04:15 to `/srv/backup/keepass` on Overlord, plus a Drive "backup-weekly" copy.
- A key-file unlock was built on a local Windows branch (`node-vault-keyfile`); Windows Hello unlock and a KeePass MCP
  server exist on local branch `node-passwords` (GREYWOLF, push disabled, machine off). Prefer that MCP server over
  this launcher if it lands.
- `.kdbx` files are deliberately excluded from `scripts/vault_private_sync.py`: never copy the database into the vault sync.
- "The vault" here means VM 103 novah-vault. Do not confuse it with the "Vault" desk lane or the `lfdesk/vault` code.

## Where NovahOS's own secrets are
- Database: set `KP_DB` to the `.kdbx` path. Entries go under a group `MCP/`, one per server (`MCP/github`). The group
  layout is a proposal; the real layout is unknown.
- NovahOS's own database unlocks headless with a key file (`KP_KEYFILE`) readable only by NovahOS's service user on
  VM 106. `KP_PW_CMD` (a command that prints a password) is also supported but not chosen. Never use either for the
  owner's main database.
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
