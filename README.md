# frugal-orchestrator

A [Claude Code](https://code.claude.com) skill + six subagent definitions that turn your main session into a **lightweight orchestrator**: the strongest model (Fable/Opus) does the thinking — classification, decomposition, synthesis, final responsibility — while file reading, research, implementation and review are routed to **cheaper workers and other vendors' models**.

**No per-token API billing.** Everything rides auth you already have:

| Channel | Auth |
|---|---|
| Claude workers (Sonnet / Opus subagents) | your Claude subscription — same session, cheaper models via `model` frontmatter |
| Codex (gpt-5.x) | OAuth from your ChatGPT subscription, via the `codex` CLI's MCP server |
| Gemini | free-tier AI Studio key (or any provider), via [PAL MCP](https://github.com/BeehiveInnovations/pal-mcp-server) |

## Why

On a strong-model session, subagents **inherit the session model and effort by default** — so every "read 15 files" helper burns tokens at flagship price. Raw MCP output (e.g. long Codex replies) also sits in your main context forever. This skill fixes both:

- every worker has an explicit cheap `model` + `effort` in its frontmatter;
- external models (Codex, Gemini) are called **through distiller agents** — the raw output stays in the worker's context, your session gets only the verified verdict.

## How it works

The orchestrator classifies each task inline (no spawn) and routes:

| Class | Route |
|---|---|
| **tiny** (1 file / rename / question) | do it yourself — delegation costs more than the work |
| **normal** (1–3 files, clear scope) | `research-sonnet` → `implementer-sonnet` → own diff check |
| **broad** (3+ files / unclear scope) | `task-router-sonnet` + parallel `research-sonnet` → implement per piece → `review-opus` |
| **high-risk** (payments, auth, secrets, migrations…) | plan + focused tests + **tri-model adversarial pass**: `review-opus` + `codex-reviewer` + `gemini-auditor` in parallel; 2-of-3 disagreement = dig deeper |

Workers (`agents/`):

- `task-router-sonnet` — read-only scoping + delegation plan (Sonnet, effort low)
- `research-sonnet` — answers one question with `file:line` evidence (Sonnet)
- `implementer-sonnet` — bounded implementation, focused checks, hard "stay in scope" rules (Sonnet)
- `review-opus` — final gate over the diff: correctness / security / data loss / tests / scope creep (Opus, effort high)
- `codex-reviewer` — cross-model second opinion via `codex` MCP, **read-only sandbox always**, distilled verdict (Sonnet courier)
- `gemini-auditor` — Gemini review / audit / 1M-context research via PAL MCP, distilled verdict (Sonnet courier)

Built-in guardrails: no deploys / force-pushes / deletes / secret rotation without explicit approval; workers may not refactor beyond scope; parallel edits to the same files require isolated worktrees; "done" is never reported without reading the real `git diff`.

## Install

```bash
git clone https://github.com/uladzemer/frugal-orchestrator.git
cd frugal-orchestrator && ./install.sh
```

or manually:

```bash
mkdir -p ~/.claude/skills/frugal-orchestrator
cp skill/SKILL.md ~/.claude/skills/frugal-orchestrator/
cp agents/*.md ~/.claude/agents/
```

Then restart Claude Code (or just start a new session). Invoke explicitly with `/frugal-orchestrator`, by asking to "implement X with Sonnet workers and Opus final review" — or let it trigger automatically on non-trivial tasks.

### Optional external channels

Without these, the four Claude workers still function; `codex-reviewer` / `gemini-auditor` will report the channel as unavailable instead of pretending.

- **Codex**: install the Codex CLI, log in with your ChatGPT account, then `claude mcp add codex --scope user -- codex mcp-server`
- **Gemini**: set up [PAL MCP](https://github.com/BeehiveInnovations/pal-mcp-server) with a (free) AI Studio key, then `claude mcp add pal --scope user -- <your-pal-launcher>`

### Requirements & caveats

- Claude Code with `model` / `effort` agent frontmatter support (2.1.x+).
- `CLAUDE_CODE_SUBAGENT_MODEL` must be **unset** — it overrides per-agent model routing with highest priority.
- `skill/SKILL.md` is written in Russian (author's working language); agent prompts are English. Adapt freely.
- The skill references a couple of author-local skills (`multi-model-routing`, `architect`, `fable-thinking`) — optional companions, not dependencies.

## License

MIT
