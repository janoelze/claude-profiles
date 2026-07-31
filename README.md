# claude-profiles

## NAME

**claude-profiles** — run Claude Code under named profiles (separate
accounts/subscriptions on one machine)

## SYNOPSIS

```
claude-profiles list
claude-profiles add <name>
claude-profiles remove <name>
claude-profiles run <name> [claude args...]
claude-profiles limits [name...]
claude-profiles dir <name>
```

## DESCRIPTION

Claude Code supports one login at a time. If you have a personal
subscription and a company one, switching means `/logout` and `/login`
every time — and their usage limits are invisible to each other.

**claude-profiles** keeps each account in its own config directory and
launches Claude Code against the one you name. Logins, settings, sessions,
and usage limits stay fully separate, so personal work never lands on the
company account and vice versa. `limits` shows every profile's session and
weekly usage in one view, without opening a session.

The profile `default` is your existing `~/.claude` login — no migration
needed.

## INSTALLATION

```
curl -fsSL https://raw.githubusercontent.com/janoelze/claude-profiles/main/install.sh | sh
```

Installs a single POSIX shell script to `~/.local/bin`. Requires `curl` and
`jq`. macOS and Linux.

## COMMANDS

**list**
: List profiles. `default` is always present.

**add** *name*
: Create a profile. Seeds `settings.json` and `CLAUDE.md` from `~/.claude`
  so your theme and preferences carry over. Log in once afterwards:
  `claude-profiles run <name>`, then `/login`.

**remove** *name*
: Delete a profile directory after confirmation. On macOS the Keychain item
  is left behind (the command prints its name).

**run** *name* [*args...*]
: Exec `claude` under the profile. Everything after the name is passed
  through, e.g. `claude-profiles run work --resume`.

**limits** [*name...*]
: Show session, weekly, and model-scoped plan usage per profile, with reset
  times. Defaults to all profiles.

```
default
  session   ██░░░░░░░░░░░░░░░░░░  12%  resets 4h 25m
  week      █████░░░░░░░░░░░░░░░  25%  resets 4d 6h
  fable     █████████░░░░░░░░░░░  46%  weekly - resets 4d 6h

work
  session   ░░░░░░░░░░░░░░░░░░░░   2%  resets 4h 45m
  week      ░░░░░░░░░░░░░░░░░░░░   0%  resets 5d 18h
```

**dir** *name*
: Print the profile's config directory. The escape hatch for custom
  wrappers: `CLAUDE_CONFIG_DIR=$(claude-profiles dir work) my-wrapper`.

## ENVIRONMENT

**CLAUDE_PROFILES_DIR**
: Where profiles live. Default: `~/.claude-profiles`.

**CLAUDE_PROFILES_BIN**
: The claude binary `run` execs. Default: first `claude` on PATH.

## FILES

`~/.claude-profiles/<name>/`
: A profile's `CLAUDE_CONFIG_DIR` — settings, sessions, history.

`~/.claude/`
: The `default` profile.

## EXAMPLES

Set up a work profile next to your personal login:

```
$ claude-profiles add work
$ claude-profiles run work        # complete /login once
```

Start a session on the right account for the task at hand:

```
$ claude-profiles run work        # company project
$ claude-profiles run default     # personal project
```

See where you stand on each plan before a long session:

```
$ claude-profiles limits
```

Handy aliases:

```
alias claude-work='claude-profiles run work'
alias climits='claude-profiles limits'
```

## NOTES

Two observations make this work:

1. `CLAUDE_CONFIG_DIR` isolates credentials, not just settings. On macOS,
   Claude Code stores OAuth tokens in the Keychain under
   `Claude Code-credentials`, and suffixes that service name with
   `sha256(<config dir>)[0:8]` whenever `CLAUDE_CONFIG_DIR` is set — so
   profile logins never collide. On Linux, tokens live in
   `<config dir>/.credentials.json`.

2. The `/usage` screen is backed by `GET
   https://api.anthropic.com/api/oauth/usage` (with the OAuth access token
   and header `anthropic-beta: oauth-2025-04-20`). `limits` calls it
   directly, which is what makes cross-profile visibility possible without
   opening sessions.

**Statusline recipe** — show the active profile inside Claude Code. The
statusline command inherits `CLAUDE_CONFIG_DIR`, so in your statusline
script:

```sh
if [ -n "$CLAUDE_CONFIG_DIR" ]; then
  printf ' [%s]' "$(basename "$CLAUDE_CONFIG_DIR")"
fi
```

## BUGS

The Keychain suffix and the usage endpoint are implementation details of
Claude Code (observed in v2.1.220), not documented API. If either changes,
`limits` breaks; `run` only relies on the documented `CLAUDE_CONFIG_DIR`.

Tokens are refreshed by Claude Code itself. If a profile hasn't been opened
in a long while, `limits` may report its token as expired — opening one
session fixes it.

## LICENSE

MIT

## SEE ALSO

claude(1), the [Claude Code settings documentation](https://code.claude.com/docs/en/settings)
