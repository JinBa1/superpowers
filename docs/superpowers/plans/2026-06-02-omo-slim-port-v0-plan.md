# omo-slim ↔ superpowers Port — v0 Implementation Plan

> **For agentic workers:** This plan implements the **v0 (prose-only, instrumented)** path of the design spec at `docs/superpowers/specs/2026-06-02-omo-slim-superpowers-port-design.md`. Steps use checkbox (`- [ ]`) syntax. v0 ships **zero enforcement hooks** except one optional log-only detector — it is an *experiment* to measure where prose gates leak under automation. v1 (state machine + enforcement hooks) is a separate later plan.

**Goal:** Stand up the gated workflow (brainstorm → plan → execute → cross-model review → verify) on omo-slim using only config, prompt-override files, and ported skills, then measure prose-gate leakage.

**Architecture:** Disposition layer only. Cheap cross-model reviewer agent (config) + ported superpowers skills (prose gates) + orchestrator append-prompt (cost-override + flow) + optional log-only detector. No omo fork; no gate state machine.

**Tech stack:** OpenCode 1.15.13, `oh-my-opencode-slim@2.0.0-beta.13`, config at `~/.config/opencode/`. Edits are config/markdown, not code.

**Targets (all under `~/.config/opencode/`):**
- `oh-my-opencode-slim.json` — agent/preset config (custom reviewer agent)
- `oh-my-opencode-slim/` — prompt-override dir (`<agent>.md`, `<agent>_append.md`) — **create**
- `skills/<name>/SKILL.md` — ported skills

**Rollback:** all changes live in `~/.config/opencode/`; back up before each task (`cp` the target). The fork repo only stores the ported skill *sources* + this plan.

---

## Task 0: Pre-flight — resolve config-structure & invocation unknowns

Two mechanisms are unconfirmed; pin them before building so later tasks are concrete. Do **not** assume.

**Files:** none (investigation + a throwaway probe).

- [ ] **Step 1: Confirm custom-agent config location.**
  The active config uses `presets.kimi.<role>`; the schema also exposes top-level `agents.<name>`. Determine which a *new* agent name (`reviewer`) must use to be instantiated.
  - Read `oh-my-opencode-slim.schema.json` `properties.agents` vs `properties.presets`.
  - Probe: add `reviewer` under the active preset AND/OR top-level `agents`, with a trivial prompt + cheap model.
  Verify: `bunx oh-my-opencode-slim@beta doctor` passes; launch opencode; confirm `@reviewer` is dispatchable. Record which location works.

- [ ] **Step 2: Confirm reviewer tool surface.**
  Identify the read-only tool IDs available to agents (`read`, `grep`, `glob`, `bash` for `git diff`) and how per-agent tool/mcp gating is expressed (`mcps`, `READONLY_FILE_OPERATIONS_RULES`).
  Verify: dispatch the probe `@reviewer` to run `git diff` + read a file; confirm it can, and cannot write.

- [ ] **Step 3: Confirm invocation mechanism.**
  Determine how opencode registers a slash-command (likely a `command/` markdown dir — NOT in JSON; the earlier `"command"` hit was the zai-vision MCP array). If non-trivial, **v0 uses skill + append-prompt invocation instead** (Task 4) and defers a native command to v1.
  Verify: either a `/gated` command fires, or document the decision to use skill-invocation.

- [ ] **Step 4: Confirm new-skill discovery.**
  Drop a throwaway `~/.config/opencode/skills/probe/SKILL.md`; confirm the orchestrator (`skills:["*"]`) sees it.
  Verify: orchestrator can list/invoke `probe`. Then delete probe + throwaway agent.

**Task verification:** a short note in the plan recording the 3 resolved mechanisms (agent location, tool IDs, invocation choice). Later tasks reference these.

---

## Task 1: Prompt-prep pass — strip vague self-judgment from omo prompts

Per spec §11.1 + Principle 4. v0 uses **append-override** (`<agent>_append.md`) to add observable checkpoints that supersede vague base latitude — avoids risky full-replace.

**Files:**
- Create: `~/.config/opencode/oh-my-opencode-slim/orchestrator_append.md`
- Create (as needed): `~/.config/opencode/oh-my-opencode-slim/fixer_append.md`

- [ ] **Step 1: Extract the 9 base prompts** from the beta bundle for audit.
  Run: `grep -nE "var [A-Z_]+_PROMPT|buildOrchestratorPrompt" ~/.cache/opencode/packages/oh-my-opencode-slim@beta/node_modules/oh-my-opencode-slim/dist/index.js`
  Read each prompt block.
- [ ] **Step 2: List vague self-judgment phrases.**
  Search each prompt for: `if struggling`, `when complex`, `clearly applicable`, `when appropriate`, `if needed`, `as needed`, `use your judgment`, `clearly dominate`. Record file + phrase.
- [ ] **Step 3: Decide per instance** — remove / convert to observable checkpoint / keep. Document the table.
- [ ] **Step 4: Write `orchestrator_append.md`** — observable checkpoints replacing the vague latitude (e.g. "Before declaring done: dispatch verification. After first failed approach: consult oracle. Editing a file not in the plan: STOP, flag it.").
- [ ] **Step 5: Write `fixer_append.md`** — close the "run validation when clearly applicable, else skip with reason" latitude (`index.js:19566`): "Always run the task's declared verification command; never skip."

**Verification:** `bunx oh-my-opencode-slim@beta doctor` passes; launch opencode and spot-check that an agent's effective prompt contains the appended checkpoints (transcript or debug output).

---

## Task 2: Cheap cross-model reviewer agent

Per spec §5.4. Model **≠ fixer**.

**Files:**
- Modify: `~/.config/opencode/oh-my-opencode-slim.json` (add `reviewer` agent — location per Task 0/Step 1)
- Create: `~/.config/opencode/oh-my-opencode-slim/reviewer.md`

- [ ] **Step 1: Back up** `oh-my-opencode-slim.json` (`cp` with timestamp).
- [ ] **Step 2: Add the `reviewer` agent** at the confirmed location, `model` = `gpt-5.4-mini` (or `glm`) — must differ from fixer (`kimi-for-coding`), read-only tools, `mcps: []`.
- [ ] **Step 3: Write `reviewer.md`** — oracle wrapper (Role/Capabilities/Behavior/Constraints, READ-ONLY, `READONLY_FILE_OPERATIONS_RULES`, file:line, concise) MINUS oracle's architecture/debug scope; PLUS the checklist from `skills/requesting-code-review/code-reviewer.md` + `subagent-driven-development/code-quality-reviewer-prompt.md`; explicit rails (checklist not "judgment"); scope-boundary ("screen diff vs plan; flag divergence/bugs/test-gaps; do NOT propose architecture — defer to oracle"); independence lines ("treat the diff as authoritative, not the implementer's summary; you have no prior reviewer's verdict").
- [ ] **Step 4: Set the `description`** to mirror the scope-boundary (for orchestrator routing).

**Verification:** launch opencode; dispatch `@reviewer` on a trivial 1-line diff with a fake plan; confirm (a) it runs on the non-kimi model, (b) returns a structured spec-compliance / code-quality verdict, (c) cannot edit files.

---

## Task 3: Port the gate skills (brainstorming, writing-plans, verification)

Per spec §5.1, §5.2, §5.3, §5.5. Source = this repo's `skills/`. Target = `~/.config/opencode/skills/`.

**Files:**
- Create: `~/.config/opencode/skills/brainstorming/SKILL.md` (+ `spec-document-reviewer-prompt.md`)
- Create: `~/.config/opencode/skills/writing-plans/SKILL.md` (+ `plan-document-reviewer-prompt.md`)
- Create: `~/.config/opencode/skills/verification-before-completion/SKILL.md`
- Create: `~/.config/opencode/skills/requesting-code-review/SKILL.md` (+ `code-reviewer.md`)

- [ ] **Step 1: Copy each SKILL.md + supporting prompt files** from `skills/<name>/` to the opencode skills dir.
- [ ] **Step 2: Adapt frontmatter** (`name`, `description`) and replace any Claude Code tool names with opencode tool IDs (Task 0/Step 2). Only `requesting-code-review` referenced CC tool names (the `Task` dispatch → omo `@reviewer`/`@oracle`).
- [ ] **Step 3: brainstorming edits** (§5.1): keep human gates + one-question-at-a-time; add the "ask oracle/council on demand" standing affordance + the light low-confidence offer.
- [ ] **Step 4: writing-plans edits** (§5.2): default exec-mode to subagent-driven; add the **plan schema** (each task declares allowed files/globs + required verification commands + task ID); defer plan-level oracle review (inline self-review only for v0).
- [ ] **Step 5: requesting-code-review edits** (§5.3): parameterize dispatch target — per-task → `@reviewer`, final → `@oracle`, high-stakes → `@council` (human-summoned). Encode the **native review topology** (per task: implement → baseline-health check → cheap review; whole: oracle review).
- [ ] **Step 6: verification-before-completion** (§5.5 v0): port the prose as-is (Iron Law). Keep strongest patterns.

**Verification:** launch opencode; run brainstorming on a toy idea — confirm it presents a design, waits for approval, writes a spec, asks for spec review. Confirm writing-plans produces a plan with the allowed-files/commands schema.

---

## Task 4: Gated-workflow skill + invocation + cost-override

Per spec §8, §9.

**Files:**
- Create: `~/.config/opencode/skills/gated-workflow/SKILL.md`
- Modify/extend: `~/.config/opencode/oh-my-opencode-slim/orchestrator_append.md` (from Task 1)

- [ ] **Step 1: Write `gated-workflow/SKILL.md`** — sequences the flow: brainstorm (human) → writing-plans (+ inline self-review) → per-task [fixer implement → verification → `@reviewer` cheap review] → `@oracle` holistic review → final verification. References the ported skills; states dispatch targets + the divergence rule as prose ("editing a file not in the plan → STOP, flag, revise plan first").
- [ ] **Step 2: Extend `orchestrator_append.md`** — cost-override ("gated flow mandatory; do not optimize away on cost/speed; gates non-negotiable") + "for implementation tasks, follow the gated-workflow skill."
- [ ] **Step 3: Invocation** — per Task 0/Step 3: either a native `/gated` command, or rely on the skill + append-prompt (orchestrator invokes gated-workflow for impl tasks). Document the choice.

**Verification:** fire a small real task ("add a function X with a test"); confirm the orchestrator follows the sequence — writes/uses a plan, dispatches `@fixer` then `@reviewer` (non-kimi model), runs verification before claiming done.

---

## Task 5: v0 instrumentation (the measurement)

Per spec §5.7. This is what makes v0 an experiment.

**Files:**
- Option A: Create a minimal log-only plugin `~/.config/opencode/plugins/gates-detector/` (+ add to `opencode.json` `plugin` array)
- Option B: Create `docs/superpowers/plans/v0-leak-log.md` (manual transcript-review tracker) in this repo
- Create: `docs/superpowers/plans/v0-failure-criteria.md` (pre-registered)

- [ ] **Step 1: Pre-register failure criteria** (`v0-failure-criteria.md`) — the 5 from §5.7: (1) completion claimed with unrun/failing tests; (2) review dispatch skipped; (3) file edited outside plan, unflagged; (4) progress past a gate with no verdict; (5) orchestrator cost-shortcut. Define how each is observed.
- [ ] **Step 2 (Option A, recommended): write a log-only `tool.execute.after` plugin** that appends gate-relevant events (tool name, agent, args summary) to `~/.config/opencode/gates-detector.log`. **No blocking, no logic** — pure logging. Doubles as opencode-hook learning + validates multi-plugin coexistence (§10 open #1) at zero risk.
  Add `"gates-detector"` (or path) to the `plugin` array in `opencode.json`.
- [ ] **Step 2 (Option B fallback): commit to manual transcript review** of the first N runs against the criteria.

**Verification:** run one task; confirm the detector log captures gate events (Option A) or the criteria are observable in the transcript (Option B).

---

## Task 6: Run & measure leaks → v0 report

- [ ] **Step 1: Run N (≥5) varied real tasks** through the gated workflow.
- [ ] **Step 2: Count occurrences** of each pre-registered failure criterion (from the log or transcripts).
- [ ] **Step 3: Write the v0 leak report** (`docs/superpowers/plans/v0-leak-report.md`) — per-gate leak rate.

**Verification:** report exists with per-criterion counts. This output sizes the v1 hook scope (build enforcement only for gates that leaked) and feeds the §10 5×5 regression decision.

---

## What this plan does NOT do (deferred to v1)

- Gate state machine, verification/divergence **enforcement** hooks, `permission.ask` blocking (spec §5.6).
- Working-tree fingerprint + per-lane state, verification-command allowlist enforcement (§5.6).
- Dynamic system-prompt injection via `experimental.chat.system.transform` (§8 v1).
- Native slash-command (if Task 0/Step 3 defers it).
- The 5×5 cross-model regression (§10) — runs after v0 measurement, gates upstream-merge-worthiness.

v1 is scoped by Task 6's leak report — build hooks only where v0 proves prose insufficient.
