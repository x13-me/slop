# Model preferences

Consulted when a pairing rotates (`SKILL.md` step 2). Recorded leanings
outrank heuristics; a same-family guess is only a hypothesis to confirm,
never an automatic substitution. Edit this file as leanings change — it is
the single place picks are recorded, and it replicates with the config tree.

| Slot | Pick | Note |
|---|---|---|
| workhorse — heavy lifting | `opencode/beam-free` | set 2026-10-22 — from the dead minimax line (M3.1 Flash, the renamed Space Bunny); 1,048,576 ctx · 131,072 out · 5 effort levels; text-only, no attachments, 30-day retention, geo-restricted availability, all accepted as facts |
| orchestrator — primary coordination | `opencode/glm-5.3-flash-free` | set 2026-10-21 — split from workhorse so the primary/delegate pair doesn't share a rate limit; 200k context assumed fine for summary-style delegation |
| light, prose-class agent (scribe) | `opencode/deepseek-v4.1-flash-free` | set 2026-10-21 — replaced mimo-v2.6-flash-free: capability-parity (200k ctx, 32k out, text+image, tools, temperature) plus tunable effort, which mimo lacks |
| review-class agent | `opencode/beam-free` | set 2026-10-22 — same tier as the workhorse by explicit user choice (longcat retired); 1M reading context, 5 effort levels; spread satisfied by glm orchestrator + deepseek scribe |
| main session default | follows the workhorse | set 2026-10-21 |

## Criteria

Privacy posture is **not** a selection criterion (decided 2026-10-21). Select on
capability, context, output limit, effort levels, tool/attachment support, and
rate-limit spread. Retention and training terms are recorded below as facts, not
as filters.

## Retired and fallback-only

| Model | Status | Note |
|---|---|---|
| `opencode/ling-*` (ling-3.1-flash, ling-3.0-flash-fin) | **retired 2026-10-11** | line deprecated fleet-wide; never propose it in a re-pair, even as a same-family match |
| `opencode/nemotron-*` | **fallback only** | demoted 2026-10-11; use only when the workhorse and the slot's pick are both unavailable, never as a slot's primary. All three live nemotron free models sit on NVIDIA trial endpoints that log sessions |
| `opencode/exo-free` | **do not use** | absent from the live catalog entirely (verified 2026-10-21: `Model unavailable`); the console docs still list it as free — that page is stale |
| `opencode/space-bunny-*` | **retired 2026-10-21** | line removed from the live catalog; the model itself lives on as `minimax-m3.1-flash-free` |
| `opencode/muse-spark-*` | **retired 2026-10-21** | line removed from the live catalog |
| `opencode/step-5-preview-free` | **gone from catalog** | was listed-but-throttled; now absent from the live list entirely |
| `opencode/minimax-m3.1-*` | **retired 2026-10-22** | the renamed Space Bunny line; gone from the live catalog |
| `opencode/longcat-*` | **retired 2026-10-22** | 2.5-preview removed; no longcat id remains in the live catalog |

## Live but not picked

Verified available on this host 2026-10-21, with the facts that decided against
each one. (beam-free was in this table until 2026-10-22, when it became the
workhorse and reviewer pick.)

| Model | Spec | Why not |
|---|---|---|
| `opencode/nemotron-3.5-super-vl-free` | 1,048,576 ctx · 131,072 out · text+image · 6 effort levels | richer effort ladder than minimax, but nemotron is fallback-only and logs sessions |
| `opencode/nemotron-3.5-lightning-free` | 262,144 ctx · 262,144 out · text only | fallback-only; text-only |
| `opencode/nemotron-3-ultra-free` | 1,000,000 ctx · 128,000 out · text only | fallback-only. Serves fine despite being absent from the public console inference catalog — do not treat it as retired |
| `opencode/mimo-v2.6-flash-free` | 200,000 ctx · 32,000 out · text+image+audio+video | no effort levels. Note the context is **200k, not 1M** — the 1M figure belonged to `mimo-v2-pro-free`, which is not in the catalog |
| `opencode/big-pickle` | 200,000 ctx · 32,000 out · text only | no attachments |
| `opencode/flint-40b-free` | 262,144 ctx · 65,536 out · text only · 5 effort levels · released 2026-10-21 | catalog-listed but fails live: ping retried 11× then `Endpoint is unavailable` (2026-10-22) |
| `opencode/ll-alpha-free`, `opencode/mimo-v2.5-free` | — | console docs list them as free; neither is in the live catalog (`Model unavailable`) |

## Source hierarchy for availability

1. `opencode models` — the live client catalog, the only authority on what is selectable.
2. A live request to the id — ground truth for "does it actually serve".
3. `models.dev/api.json` — capability metadata (limits, effort levels, modalities). A superset: it also carries ids the client does not expose.
4. `https://opencode.ai/v2/docs/console/models/` — pricing and retention terms only. The model tables there lag the catalog; it still lists `ll-alpha-free`, `exo-free`, and `mimo-v2.5-free`.

Unset slots are asked, not guessed. Every pick still obeys the spread rule:
at least two distinct base models across the agent set, or the main session
and every subagent contend for the same free-tier rate limit. A pick missing
from a host's own `opencode models` list is a rotation on that host, not a
pick to force. Short-lived models are acceptable here — this file is
regularly edited, and a rotation is a five-line change.
