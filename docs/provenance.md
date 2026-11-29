# Skills provenance — soysauce (all agents), 2026-11-28

Every skill visible to any agent on this host, classified by ownership. Verified
by content (SKILL.md frontmatter/body, LICENSE files, distinctive-sentence search
against GitHub, skills.sh), not by name. Upstream refs are the `main` HEAD at
classification time.

Ownership classes: `user-authored` | `upstream repo@ref` | `upstream-derived
fork` | `plugin-shipped` | `builtin` | `project-local`.

## Per-location inventory

### Before migration

| Location | Count | Ownership |
|---|---|---|
| `~/.config/opencode/skills/` | 64 | 2 user-authored, 25 upstream pristine, 37 upstream-derived forks (byte-identical copy at `~/GitHub/x13-me/vibez.nix/opencode-kit/skills/`, verified with `diff -qr`) |
| `~/.vibe/config.toml` `skill_paths` | — | pointed at the vibez.nix kit copy above; that is how Vibe saw the 64 |
| `~/.vibe/skills/` | 0 | did not exist |
| `~/.agents/skills/` | 6 | plugin-shipped (paseo*) — untouched |
| `~/.claude/skills/` | 6 | plugin-shipped (paseo*) — untouched |
| Vibe builtins in mistral-vibe package (`/nix/store/*-mistral-vibe-*/.../vibe/plugins/builtins/vibe/skills`) and mounted plugin copies under `~/.vibe/logs/session/plugins/packages/*/skills` | 5 | builtin (vibe:*) — read-only, list only |
| Project-level skill dirs under `~/GitHub` (maxdepth 4) | 1 | `~/GitHub/x13-me/vibez.nix/opencode-kit/skills` (the kit copy above) |

### After migration

| Location | Count | Ownership |
|---|---|---|
| `slop/skills/` (this repo, agentskills.io layout) | 24 | 2 user-authored + 22 upstream-derived forks, now user-owned; this repo is the `skills` CLI source for those 24 |
| `~/.agents/skills/` | 70 | single install location both agents read: 24 from slop, 40 installed pristine from upstream, 6 paseo* (plugin-shipped, untouched); lock at `~/.agents/.skill-lock.json` |
| `~/.vibe/skills/` | 0 | empty (removed: no duplication; Vibe resolves via `~/.agents/skills`) |
| `~/.vibe/config.toml` `skill_paths` | — | vibez.nix entry removed |
| `~/.config/opencode/skills/` | — | not used; OpenCode reads `~/.agents/skills` |
| `~/.claude/skills/` | 6 | plugin-shipped, unchanged |
| Vibe builtins | 5 | unchanged, read-only |
| `~/GitHub/x13-me/vibez.nix` | — | local checkout removed with `rmz`; GitHub remote deletion is the user's manual step |

Precedence: Vibe ranks `~/.vibe/skills` (empty) above `~/.agents/skills`; OpenCode ranks
`~/.config/opencode/skills` (absent) above `~/.agents/skills`. In practice both now
resolve every name from `~/.agents/skills`.

Upstream installs (all `--copy`, `-g`, agent `universal`, recorded in the lock):
`skills add mattpocock/skills -s codebase-design -s writing-for-agents -s pr -s grill-me -s grill-with-docs -s handoff -s loop-me -s prototype -s research -s retro -s to-questionnaire -s to-spec -s triage -s wait-what -s wizard -s writing-beats -s writing-fragments -s writing-shape`
`skills add openai/skills -s gh-address-comments -s gh-fix-ci -s pdf -s security-best-practices -s yeet`
`skills add anthropics/skills -s frontend-design -s skill-creator -s mcp-builder`
`skills add cursor/plugins -s bro -s deslop -s cli-for-agents -s continual-learning -s control-cli -s control-ui -s fix-ci -s fix-merge-conflicts -s loop-on-ci`
`skills add kdcokenny/opencode-workspace -s code-review -s plan-protocol -s plan-review -s code-philosophy -s frontend-philosophy`

Updates: edit `skills/` here, then `skills update` (lock-tracked, auditable).
After `x13-me/slop` is pushed, re-point the 24 with
`skills remove --skill '*' && skills add x13-me/slop -s '*' -a universal -g -y --copy`
so the lock source is the GitHub repo instead of the local path.

## Per-skill table — the 64 kit skills

Upstream refs: mattpocock/skills @ `bbadaa631c37af594e5a05c9cefacd9956136b18`
(MIT) · openai/skills @ `49f948faa9258a0c61caceaf225e179651397431`
(.curated; no repo-level license file) · anthropics/skills @
`e4bb5d960d87126ff3b3a8af1a104b7db67560ba` (Apache-2.0, per-skill LICENSE.txt) ·
cursor/plugins @ `b7b93c36be9bcc36a74db438e0fd385d660bc559` (pstack /
cursor-team-kit / cli-for-agent / continual-learning plugins) ·
kdcokenny/opencode-workspace @ `7b34c0711bfc371c2d94ccb856d81019150f01de`
(MIT) · humanlayer/skills @ `4d69d20f6e9b57b4fcf0d501ccfb1be961f0f329`
(credited inside `pr`).

"pristine" = identical to upstream except the added
`metadata: opencode/autoinvoke: false` packaging line. "fork" = content edits
(see classification notes). `skills/` = migrated into this repo under
`skills/<name>/`.

### user-authored (migrated)

| Skill | Class | Notes |
|---|---|---|
| nix | user-authored | house style (Isabel Roses rules + this user's flakes) |
| model-pairings | user-authored | fleet host pairings (cregg, wsl, ...) |

### upstream repo@ref, pristine (not vendored; reinstall via `skills add`)

| Skill | Upstream | License | Reinstall |
|---|---|---|---|
| codebase-design | mattpocock/skills@bbadaa6 `skills/engineering/codebase-design` | MIT | `skills add mattpocock/skills -s codebase-design` |
| writing-for-agents | mattpocock/skills@bbadaa6 `skills/productivity/writing-for-agents` | MIT | `skills add mattpocock/skills -s writing-for-agents` |
| pr | mattpocock/skills@bbadaa6 `skills/engineering/pr` | MIT | `skills add mattpocock/skills -s pr` (local copy also carries CREDITS.md attributing the Summary section to Dex Horthy's humanlayer show-me skill) |
| gh-address-comments | openai/skills@49f948f `skills/.curated/gh-address-comments` | none stated | `skills add openai/skills -s gh-address-comments` |
| gh-fix-ci | openai/skills@49f948f `skills/.curated/gh-fix-ci` | none stated | `skills add openai/skills -s gh-fix-ci` |
| pdf | openai/skills@49f948f `skills/.curated/pdf` | none stated | `skills add openai/skills -s pdf` |
| security-best-practices | openai/skills@49f948f `skills/.curated/security-best-practices` | none stated | `skills add openai/skills -s security-best-practices` |
| yeet | openai/skills@49f948f `skills/.curated/yeet` | none stated | `skills add openai/skills -s yeet` |
| frontend-design | anthropics/skills@e4bb5d9 `skills/frontend-design` | Apache-2.0 | `skills add anthropics/skills -s frontend-design` |
| skill-creator | anthropics/skills@e4bb5d9 `skills/skill-creator` | Apache-2.0 | `skills add anthropics/skills -s skill-creator` |
| mcp-builder | anthropics/skills@e4bb5d9 `skills/mcp-builder` (older snapshot, pre-SDK-v2) | Apache-2.0 | `skills add anthropics/skills -s mcp-builder` |
| bro | cursor/plugins@b7b93c3 `pstack/skills/bro` | — | `skills add cursor/plugins -s bro` (plugin pstack) |
| deslop | cursor/plugins@b7b93c3 `cursor-team-kit/skills/deslop` | — | `skills add cursor/plugins -s deslop` |
| cli-for-agents | cursor/plugins@b7b93c3 `cli-for-agent/skills/cli-for-agents` | — | `skills add cursor/plugins -s cli-for-agents` |
| continual-learning | cursor/plugins@b7b93c3 `continual-learning/skills/continual-learning` | — | `skills add cursor/plugins -s continual-learning` |
| control-cli | cursor/plugins@b7b93c3 `cursor-team-kit/skills/control-cli` | — | `skills add cursor/plugins -s control-cli` |
| control-ui | cursor/plugins@b7b93c3 `cursor-team-kit/skills/control-ui` | — | `skills add cursor/plugins -s control-ui` |
| fix-ci | cursor/plugins@b7b93c3 `cursor-team-kit/skills/fix-ci` | — | `skills add cursor/plugins -s fix-ci` |
| fix-merge-conflicts | cursor/plugins@b7b93c3 `cursor-team-kit/skills/fix-merge-conflicts` | — | `skills add cursor/plugins -s fix-merge-conflicts` |
| loop-on-ci | cursor/plugins@b7b93c3 `cursor-team-kit/skills/loop-on-ci` | — | `skills add cursor/plugins -s loop-on-ci` |
| code-review | kdcokenny/opencode-workspace@7b34c07 `src/skills/code-review` | MIT | upstream repo, not on skills.sh |
| plan-protocol | kdcokenny/opencode-workspace@7b34c07 `src/skills/plan-protocol` | MIT | upstream repo |
| plan-review | kdcokenny/opencode-workspace@7b34c07 `src/skills/plan-review` | MIT | upstream repo |
| code-philosophy | kdcokenny/opencode-workspace@7b34c07 `src/skills/code-philosophy` | MIT | upstream repo |
| frontend-philosophy | kdcokenny/opencode-workspace@7b34c07 `src/skills/frontend-philosophy` | MIT | upstream repo |

### upstream-derived forks (22 with real edits migrated to `skills/`; 15 packaging-only forks not vendored)

| Skill | Upstream | Edits | In `skills/` |
|---|---|---|---|
| ask-matt | mattpocock/skills@bbadaa6 | dropped one orientation sentence | yes |
| diagnosing-bugs | mattpocock/skills@bbadaa6 | step 2 wording | yes |
| grilling | mattpocock/skills@bbadaa6 | sub-agent wording | yes |
| implement | mattpocock/skills@bbadaa6 | slash-form skill refs, dropped ticket-fetch line | yes |
| implement-spec | mattpocock/skills@bbadaa6 | subagent wording, slash-form refs | yes |
| improve-codebase-architecture | mattpocock/skills@bbadaa6 | dropped "fresh context window" | yes |
| teach | mattpocock/skills@bbadaa6 | workspace-path sentence, quiz wording | yes |
| to-tickets | mattpocock/skills@bbadaa6 | parent-issue section wording | yes |
| wayfinder | mattpocock/skills@bbadaa6 | label-vocabulary sentence, type-resolution clause | yes |
| arena | cursor/plugins@b7b93c3 pstack | model defaults (opus-5-5-max/gpt-5.6-sol/grok-4.7), synthesis note | yes |
| automate-me | cursor/plugins@b7b93c3 pstack | dropped poteto-mode ref | yes |
| correct | cursor/plugins@b7b93c3 pstack | test-behavior wording | yes |
| figure-it-out | cursor/plugins@b7b93c3 pstack | show-me-your-work logging in description | yes |
| how | cursor/plugins@b7b93c3 pstack | pstack-models.mdc role-line model resolution, complexity step | yes |
| interrogate | cursor/plugins@b7b93c3 pstack | rewritten: per-model reviewers, no auto-apply | yes |
| no-comments | cursor/plugins@b7b93c3 pstack | Cursor Task tool -> generic subagent tool | yes |
| principle-attack-the-premise | cursor/plugins@b7b93c3 pstack | census-of-actors framing, Why/Pattern/Stop | yes |
| swarm | cursor/plugins@b7b93c3 pstack | default grok-4.7-xhigh-fast, N semantics, result table | yes |
| technical-writing | cursor/plugins@b7b93c3 pstack | four-layers framing, word-list rule | yes |
| unslop | cursor/plugins@b7b93c3 pstack | "must always apply", Process section | yes |
| why | cursor/plugins@b7b93c3 pstack | MCP evidence categories, pstack-models.mdc role lines | yes |
| screenshot | openai/skills@49f948f .curated | fully rewritten for KDE Plasma/Wayland (spectacle) | yes |
| grill-me | mattpocock/skills@bbadaa6 | packaging metadata only | no — `skills add mattpocock/skills -s grill-me` |
| grill-with-docs | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| handoff | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| loop-me | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| prototype | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| research | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| retro | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| to-questionnaire | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| to-spec | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| triage | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| wait-what | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| wizard | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| writing-beats | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| writing-fragments | mattpocock/skills@bbadaa6 | packaging metadata only | no |
| writing-shape | mattpocock/skills@bbadaa6 | packaging metadata only | no |

Marker note: 31 of the 64 carry `agents/openai.yaml` — that is the Codex-pack
packaging marker (display_name/short_description), not the source repo. Sources
were verified by content, per the tables above.

## Other locations

| Location | Skills | Class |
|---|---|---|
| `~/.agents/skills/` | paseo, paseo-advisor, paseo-committee, paseo-handoff, paseo-help, paseo-plugin | plugin-shipped (left untouched) |
| `~/.claude/skills/` | same 6 paseo* | plugin-shipped (left untouched) |
| mistral-vibe builtins (`/nix/store/*-mistral-vibe-*/.../builtins/vibe/skills`, mounted copies under `~/.vibe/logs/session/plugins/packages/*/skills`) | create-plugin, import, skill-creator, vibe, worktree | builtin (`vibe:*`), read-only, list only |

Note: upstream `skill-creator` (anthropics) and builtin `vibe:skill-creator`
share a name; they are different skills in different locations.
