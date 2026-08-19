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
claude-profiles sessions [name...]
claude-profiles move <session> <name> [options...]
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
: Exec `claude` under the profile, printing which profile is active on
  startup. Everything after the name is passed through, e.g.
  `claude-profiles run work --resume`.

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

**sessions** [*name...*]
: List conversations per profile, newest first: id, size, age, directory,
  and the title Claude gave the conversation. A `*` marks sessions started
  in the current directory. Defaults to all profiles. `-n` sets how many
  per profile (default 10), `--here` limits the list to this directory.

```
default
  * 8deabad3   601K  now  ~/src/site                  Fix the pricing table layout
    5d8286cf   970K  21m  ~/src/stacks                Three.js tool deployment setup

work
    17c871f3    21K   3d  ~/src/gitlab-static-pages   Redirect map cleanup
```

**move** *session* *name* [*options*]
: Move a conversation to another profile, history intact — for when you
  notice halfway through that a session belongs on the other account.
  *session* is `.` (the newest one started in this directory), `last`, an
  id or id prefix, or part of the title. The source profile is worked out
  from where the session lives.

: `-r`, `--resume` picks the conversation straight back up, in the
  directory it was started in. `--fork` resumes it under a new session id.
  `--copy` leaves the original in place, `--from` names the source profile
  when both have a match, `--dry-run` shows what would move, `-y` skips the
  confirmation, and `--porcelain` prints `<id><tab><cwd>` for scripts.

```
$ claude-profiles move . work
default -> work
  session   fb9258dd-41ee-4294-8486-ba889fc98d17
            "Dynamic commercial box ACF override"
  cwd       ~/src/gitlab-static-pages
  moving    transcript 44K, 3 subagent transcript(s), 12 rewind snapshot(s)
  dropping  2 cloud-session record(s) (they pin the transcript to default)
move it? [y/N] y

moved. resume it with:
  cd ~/src/gitlab-static-pages
  claude-profiles run work --resume fb9258dd-41ee-4294-8486-ba889fc98d17
```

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

`<config dir>/projects/<encoded cwd>/<session id>.jsonl`
: One conversation. The directory name is the cwd with every `/` and `.`
  turned into a `-`. `move` relocates this file plus the session's
  sidecars: `<session id>/subagents/` next to it, `file-history/<session
  id>/` (the snapshots `/rewind` restores), and `session-env/<session id>/`.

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

Move a conversation you started on the wrong account, and carry on where
you left off:

```
$ claude-profiles move . work -r
```

Handy aliases:

```
alias claude-work='claude-profiles run work'
alias climits='claude-profiles limits'
```

## NOTES

Three observations make this work:

1. `CLAUDE_CONFIG_DIR` isolates credentials, not just settings. On macOS,
   Claude Code stores OAuth tokens in the Keychain under
   `Claude Code-credentials`, and suffixes that service name with
   `sha256(<config dir>)[0:8]` whenever `CLAUDE_CONFIG_DIR` is set — so
   profile logins never collide. On Linux, tokens live in
   `<config dir>/.credentials.json`.

2. A conversation is a file. Claude Code resolves `--resume <id>` against
   every project directory in the active config dir, so a session moved
   into another profile is simply found there — no import step, no
   re-typing. Transcripts do carry `bridge-session` records stamped with
   the owning account's uuid; `move` drops them so the resumed conversation
   opens a fresh cloud session under the target account.

3. The `/usage` screen is backed by `GET
   https://api.anthropic.com/api/oauth/usage` (with the OAuth access token
   and header `anthropic-beta: oauth-2025-04-20`). `limits` calls it
   directly, which is what makes cross-profile visibility possible without
   opening sessions.

## BUGS

The Keychain suffix and the usage endpoint are implementation details of
Claude Code (observed in v2.1.220), not documented API. If either changes,
`limits` breaks; `run` only relies on the documented `CLAUDE_CONFIG_DIR`.

`move` relocates a conversation, not its billing history: whatever the
session already spent stays on the plan that spent it. The target profile
also asks for directory trust once, the first time it sees that directory.
Moving a session that is open in another window would leave that process
writing to a transcript that is no longer there, so `move` refuses unless
you pass `--force`. The layout it walks (`projects/`, `file-history/`,
`session-env/`) is likewise observed behaviour, not documented API.

Tokens are refreshed by Claude Code itself. If a profile hasn't been opened
in a long while, `limits` may report its token as expired — opening one
session fixes it.

## LICENSE

MIT

## SEE ALSO

claude(1), the [Claude Code settings documentation](https://code.claude.com/docs/en/settings)
