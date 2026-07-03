# frugal-orchestrator

**Your strongest model should think, not grep.**

🇷🇺 [Читать по-русски](README.ru.md)

A [Claude Code](https://code.claude.com) skill + six subagent definitions that turn your main session into a **lightweight orchestrator**: the flagship model (Fable/Opus) does the thinking — classification, decomposition, synthesis, final responsibility — while file reading, research, implementation and review are routed to **cheaper Claude workers and other vendors' models** (Codex, Gemini). All on subscriptions you already pay for. No per-token API billing.

## The problem

If you run Claude Code on a strong model, three defaults quietly burn your weekly limit:

1. **Subagents inherit the session model *and* reasoning effort** unless told otherwise. Every innocent "scan these 15 files" helper runs at flagship price with maximum thinking budget. On the author's usage stats, **92% of consumption came from subagent-heavy sessions**.
2. **Raw MCP output lives in your context forever.** Ask Codex for a review over MCP and its 30 KB reply sits in the main session until you `/clear` — the author measured **15% of usage** as MCP results idling in context.
3. **The strongest model reads files itself.** Cat-ing configs and grepping call sites is courier work; paying flagship rates for it is how a week's limit dies by Wednesday.

## What it does

The orchestrator classifies every task inline (no spawn — classification is free) and routes it:

| Class | Route |
|---|---|
| **tiny** — 1 file, rename, a question | does it itself. *The cheapest action is not spawning:* delegation would cost more than the work |
| **normal** — 1–3 files, clear scope | `research-sonnet` → `implementer-sonnet` → orchestrator's own diff check |
| **broad** — 3+ files, unclear scope | `task-router-sonnet` + parallel `research-sonnet` workers → implement per piece → `review-opus` |
| **high-risk** — payments, auth, secrets, migrations | plan + focused tests + **tri-model adversarial review**: Claude Opus, Codex and Gemini judge the same diff in parallel; a 2-of-3 disagreement means dig deeper |

## The workers

Six agent definitions (`agents/`), each with an explicit cheap `model` + `effort` pinned in frontmatter — nothing silently inherits the flagship:

| Agent | Model | Job |
|---|---|---|
| `task-router-sonnet` | Sonnet, effort low | read-only scoping of broad tasks, proposes a delegation plan |
| `research-sonnet` | Sonnet | answers one question with `file:line` evidence, not essays |
| `implementer-sonnet` | Sonnet | bounded implementation with hard "stay in scope" rules; stops and reports instead of improvising |
| `review-opus` | Opus, effort high | final gate over the diff: correctness, security, data loss, tests, scope creep |
| `codex-reviewer` | Sonnet courier | cross-model second opinion via the `codex` MCP server — **read-only sandbox, always** |
| `gemini-auditor` | Sonnet courier | Gemini review / audit / 1M-context research via PAL MCP |

The last two are **distiller agents** — the pattern that fixes context pollution. They call the external model *inside their own context*, spot-check its claims against the actual code, and return only a verified verdict. The raw 30 KB reply never touches your main session.

## Why people need it

- **Weekly limits are the real currency.** Flagship models on subscription plans are metered; spending them on grep is waste with no upside.
- **Cross-model review catches what self-review can't.** A model reviewing its own plan shares its own blind spots. Codex and Gemini don't. Three vendors disagreeing about your payment-flow diff is the cheapest bug report you'll ever get.
- **No new billing.** Claude workers ride your Claude subscription. Codex authenticates with OAuth from your ChatGPT subscription (via the official `codex` CLI's MCP server). Gemini runs through [PAL MCP](https://github.com/BeehiveInnovations/pal-mcp-server) on a free AI Studio key. Zero metered API contracts.
- **Guardrails are built into the prompts**, not into hope: no deploys / force-pushes / deletes / secret rotation without explicit approval; workers may not refactor beyond scope; parallel edits to the same files require isolated worktrees; "done" is never reported without reading the real `git diff`.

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

Restart Claude Code (or start a new session). Invoke with `/frugal-orchestrator`, by asking to *"implement X with Sonnet workers and Opus final review"* — or let it trigger automatically on non-trivial tasks.

### Optional external channels

Without these, the four Claude workers still function; `codex-reviewer` / `gemini-auditor` will honestly report the channel as unavailable instead of pretending to review.

- **Codex**: install the Codex CLI, log in with your ChatGPT account, then
  `claude mcp add codex --scope user -- codex mcp-server`
- **Gemini**: set up [PAL MCP](https://github.com/BeehiveInnovations/pal-mcp-server) with a (free) AI Studio key, then
  `claude mcp add pal --scope user -- <your-pal-launcher>`

### Requirements & caveats

- Claude Code with `model` / `effort` agent frontmatter support (2.1.x+).
- `CLAUDE_CODE_SUBAGENT_MODEL` must be **unset** — it overrides per-agent model routing with highest priority.
- `skill/SKILL.md` is written in Russian (the author's working language); agent prompts are English. Adapt freely — it's MIT.
- The skill references a couple of author-local companion skills (`multi-model-routing`, `architect`, `fable-thinking`) — optional, not dependencies.

## License

MIT
