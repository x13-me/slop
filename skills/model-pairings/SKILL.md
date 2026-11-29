---
name: model-pairings
description: Audit and update agent:model pairings to the currently available models. Use when an agent's model is missing, rotated, or deprecated, when the user asks to refresh, sync, or check model pairings, or to bring fleet hosts' pairings up to date.
argument-hint: "Optional scope: a host name (e.g. cregg), or 'fleet' for every host"
---

# Model Pairings

Keep every **pairing** pointed at a model that exists. A pairing is a
`provider/model#variant` string in one place:

| Location | Shape |
|---|---|
| `~/.config/opencode/agents/<name>.md` | `model:` frontmatter line |
| `opencode.json(c)`, top level | `"model"` — the main session's default |
| `opencode.json(c)`, `agents.<name>` | `"model"` string, or a `{providerID, model, variant}` object |
| Project `./opencode.json(c)`, `./.opencode/…` | same shapes, higher precedence than global |

Models **rotate**: providers retire and rename them, and a stale pairing fails
at request time, not config time. The `opencode models` catalog is the
availability source and is identical everywhere — **authentication is
optional** (keyless hosts run the fleet's models fine; `auth.json` only adds
access to extra services), so it never gates availability. Still judge each
host against its own freshly fetched list, because the audit runs where that
host's configs live.

## 1. Audit

```bash
scripts/pairings-audit.sh            # this host's live list
scripts/pairings-audit.sh models.txt # a saved list from another host
```

The script scans every location in the table, diffs each pairing against the
`opencode models` list, and prints `CURRENT` / `ROTATED` per pairing plus the
base-model spread. Done when every pairing in scope appears in the output — a
pairing the script never printed is a location it never scanned.

`#variant` suffixes (`#high`, `#medium`) are not listed by `opencode models`;
the audit checks the base model only, so a variant stays unverified until the
smoke test in step 3.

## 2. Re-pair every ROTATED entry

**Scope:** the current host's configs only. Fleet hosts change when the user
names them or says "fleet" (step 4) — a push performed earlier is not standing
permission for the next change.

Consult `preferences.md` in this skill's directory first — recorded leanings
outrank heuristics. A same-family swap (next version, same line) is a
hypothesis to confirm, never an automatic substitution: a rotation is a
provider retiring a model, and the successor is a choice, not a fact.

- Preference covers the slot → propose exactly that; show old → new.
- Preference silent → present the same-provider candidates from the host's
  `opencode models` list and ask.
- **Spread** across agents: two distinct base models minimum. One shared model
  makes the main session and every subagent contend for the same free-tier
  rate limit.
- **Carry** the `#variant` only when the base model is unchanged: a variant
  belongs to a model, so a changed base model starts bare.
- Edit only the pairing line — frontmatter `model:` or the JSON `"model"`
  value. Everything else stays byte-identical.

## 3. Verify

- Re-run the audit: zero `ROTATED`, spread rule holds.
- Smoke test each changed pairing:
  `opencode run --agent <name> --model <provider/model#variant> "ping"` — a
  model-resolution error means the pairing is still broken.
  The `--model` flag is not optional: `opencode run --agent <name>` on its own
  runs on the global default, not the agent's own pairing, so a test without it
  proves nothing about the agent file.
- Confirm the service actually adopted the new pairing:
  `opencode debug agents` lists the effective per-agent registry the running
  service will use. A real subagent spawn is the final proof — the model it
  reports is the one that answered.
- Existing sessions keep their stored model; new sessions pick up the change.
  `opencode reload` refreshes the running service's config.

## 4. Fleet scope

When the user names hosts or says "fleet": audit each host against its own
list, over `ssh` (a non-interactive ssh shell may not have opencode on `PATH`,
so wrap in `zsh -ic`, and the script ships in the config tree on every host):

```bash
ssh <host> 'zsh -ic "opencode models > /tmp/models.txt && $HOME/.config/opencode/skills/model-pairings/scripts/pairings-audit.sh /tmp/models.txt"'
```

Edit the pairing lines on that host, re-run its audit, and keep the config
tree in parity — the picks live in `preferences.md` in this skill's directory,
which ships to every host. There is no separate fleet runbook: an earlier
version of this file pointed at `/home/user/kobo-emu/OPENCODE_FLEET.md`, which
does not exist (that path is an unrelated Kobo e-reader project). The spread
rule applies fleet-wide. Report per host: agent, old → new, final spread.

Reach hosts by their `~/.ssh/config` **alias** (`wsl`, `nixtainer`, `cregg`),
not by FQDN. The FQDNs match only the `Host *` catch-all and lose the alias's
`User` and `ForwardAgent` settings, which surfaces as "Too many
authentication failures".

If `opencode models` fails with `Location plugins did not finish activating`,
that is the locally-built `token-cost` plugin failing to load, not a catalog
problem — it has broken on every opencode update so far. Re-run the command;
it recovers on retry. If it keeps failing, the plugin is what needs fixing.
