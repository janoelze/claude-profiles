# claude-profiles — briefing

## What

A single POSIX shell script that lets developers run Claude Code under named
profiles — separate accounts/subscriptions (e.g. work vs. personal) that
coexist on one machine — plus a `limits` view showing plan usage for every
profile at once.

## Why it works (the two tricks)

1. **`CLAUDE_CONFIG_DIR`** isolates everything: settings, sessions, history,
   and credentials. On macOS, Claude Code suffixes its Keychain entry with
   `sha256(<config dir>)[0:8]` when the var is set (verified in binary
   v2.1.220, service name `Claude Code-credentials-<hash>`), so OAuth logins
   never collide. On Linux/Windows credentials live in
   `<config dir>/.credentials.json`.
2. **`GET https://api.anthropic.com/api/oauth/usage`** with the profile's
   OAuth access token (+ header `anthropic-beta: oauth-2025-04-20`) returns
   the same data as `/usage`: `five_hour` and `seven_day` utilization %,
   reset timestamps, and model-scoped weekly limits.

## Decisions (locked)

- **One file, POSIX sh.** No install step beyond "put it on PATH". Deps:
  `jq`, `curl`, `security` (macOS) / none extra (Linux). No config file.
- **Profile = directory.** `~/.claude-profiles/<name>/` is the profile's
  `CLAUDE_CONFIG_DIR`. The reserved name `default` maps to `~/.claude`
  (the login you already have). No metadata, no registry — `list` is `ls`.
- **Subcommands:** `list`, `add <name>`, `remove <name>`, `run <name>
  [claude args…]`, `limits [name…]`, `dir <name>`, `help`. Nothing else.
- `add` seeds `settings.json` and `CLAUDE.md` from `~/.claude` when present
  (so themes and preferences carry over), tells the user to `run <name>` +
  `/login` once. No flags.
- `run` execs `claude` (first hit on PATH, override with
  `$CLAUDE_PROFILES_BIN`) with `CLAUDE_CONFIG_DIR` set.
- `dir` prints the profile's config dir — the composability escape hatch for
  people with their own wrappers (sandboxes, aliases):
  `CLAUDE_CONFIG_DIR=$(claude-profiles dir work) my-claude-wrapper`.
- `limits` renders per-profile blocks with 20-char bars, green/yellow/red at
  70/90%, relative reset times. Fails soft per profile (not logged in /
  expired token / HTTP error → one dim line).
- `run` announces the active profile on startup (one line to stderr), so
  there's never doubt about which account a session is on.
- **Non-goals:** auto-switching by directory (users can build it on `dir`),
  Windows, removing/renaming the default profile, any daemon/cache.

## Repo layout

```
claude-profiles   # the script
install.sh        # curl | sh installer -> ~/.local/bin
README.md         # man-page structure: NAME, SYNOPSIS, DESCRIPTION, …
LICENSE           # MIT
```

- **Install:** `curl -fsSL https://raw.githubusercontent.com/janoelze/claude-profiles/main/install.sh | sh`.
  Installer copies the script to `~/.local/bin/claude-profiles`, chmod +x,
  warns if that dir isn't on PATH. No sudo, no package managers.
- **README follows unix man-page conventions:** NAME, SYNOPSIS, DESCRIPTION,
  COMMANDS, ENVIRONMENT, FILES, EXAMPLES, NOTES (the two tricks), BUGS,
  LICENSE.

## Tone

Lofi. Short help text. No emoji in output. No colors except the bars and
severity. Errors are one line and actionable.
