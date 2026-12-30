# pi-profiles

Experimental **profiles** for [Pi](https://pi.dev) — each profile is a completely
isolated Pi agent configuration directory, so you can A/B different agent
architectures (system prompts, tools, extensions, models, MCP servers) without
touching your main setup.

Pi already supports this via `PI_CODING_AGENT_DIR` / `--agent-dir`; this repo
just adds an ergonomic picker and a profile-aware launcher.

## What's here

| File | Purpose |
|---|---|
| `bin/pi` | Profile-aware shim that delegates to the managed Pi launcher (`~/.pi/agent/bin/pi`). |
| `bin/pi-active-profile.sh` | Shared profile resolver. Reads `~/.pi/profiles/.active` on launch, falling back to the base config. |
| `bin/install-managed-hook` | Adds the resolver to the supported managed launcher so direct calls and existing shells that bypass the shim also honor the selection. |
| `bin/pi-profile` | TUI profile picker + small CLI. Also installable/symlinked as `pi-profiles`. |

## Installation

```sh
mkdir -p ~/.pi/profiles ~/.pi/bin
cp bin/pi bin/pi-profile bin/pi-active-profile.sh ~/.pi/bin/
chmod +x ~/.pi/bin/pi ~/.pi/bin/pi-profile
ln -sf ~/.pi/bin/pi-profile ~/.pi/bin/pi-profiles
sh bin/install-managed-hook

# Make the shim win over the stock launcher for new shells (add once).
echo 'export PATH="$HOME/.pi/bin:$PATH"' >> ~/.zshrc
```

Install the managed hook to cover existing shells (including long-lived tmux
panes) and anything that invokes `~/.pi/agent/bin/pi` directly. If you reinstall
Pi and it replaces the launcher, rerun `sh bin/install-managed-hook`; the shim
continues to work independently. Explicit `PI_CODING_AGENT_DIR` and
`--agent-dir` overrides still take precedence. Already-running Pi processes
must be relaunched to use a different profile.

## Usage

Run the picker (opens the TUI when stdout is a terminal and no arguments are given):

```sh
pi-profiles
```

The TUI lists every profile under `~/.pi/profiles/` plus the pseudo-profile
`coding-base` (your stock `~/.pi/agent` directory):

- **↑ / ↓** move
- **Enter** — activate the profile and restart every running Pi agent in the
  current tmux session (sends double Ctrl-C within 500ms, waits for exit, relaunches via the shim with `--continue` so each agent resumes the most recent session in that profile/cwd; Pi creates a new session if none exists)
- **n** — create a new profile (cloned from the currently selected one)
- **d** — delete the highlighted custom profile (`coding-base` is protected)
- **q / Esc / Ctrl-C** — quit

Optional CLI (never required):

```sh
pi-profile list
pi-profile current
pi-profile new <name> [--from <name>]
pi-profile use <name> [--restart] [--session <name>]
pi-profile restart [--session <name>] [--dry-run]
pi-profile remove <name>
```

## How profiles are stored

```
~/.pi/profiles/
├── .active                 # name of the active profile (absent = coding-base)
├── exp-a/                  # a full Pi agent dir:
│   ├── settings.json
│   ├── SYSTEM.md
│   ├── extensions/
│   ├── skills/
│   ├── prompts/
│   ├── themes/
│   ├── mcp.json
│   ├── models.json
│   ├── auth.json -> ~/.pi/agent/auth.json   (symlinked to share credentials)
│   ├── npm/                # packages install here, isolated per profile
│   └── sessions/           # isolated session history
└── exp-b/
```

New profiles are created by copying the config files from the source profile:
`settings.json`, `SYSTEM.md`/`APPEND_SYSTEM.md`, `AGENTS.md`, `keybindings.json`,
`mcp.json`, `models.json`, `optimized-tool-descriptions.json`, and the
`extensions/`, `skills/`, `prompts/`, `themes/` directories. Relative local
package paths in `settings.json` are rewritten to absolute paths so they keep
resolving from the new directory. `auth.json` is symlinked rather than copied
so token refreshes stay shared.

## Notes / gotchas

- The managed Pi installation (`~/.pi/agent/install`, `bin/pi`) stays shared;
  profiles only isolate configuration.
- Sessions and npm package installs are per-profile by default (default session
  dir is `<agent-dir>/sessions`; npm packages are installed into
  `<agent-dir>/npm`). Set `PI_CODING_AGENT_SESSION_DIR` to share session history
  across profiles if desired.
- Pi passes `--agent-dir` on to processes it spawns, so subagents inherit the
  active profile.
- Extensions that read files from the agent dir should resolve
  `process.env.PI_CODING_AGENT_DIR || ~/.pi/agent` instead of hardcoding the
  path, otherwise they will keep reading the default profile's files.
