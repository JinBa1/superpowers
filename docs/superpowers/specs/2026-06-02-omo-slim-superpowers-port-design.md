# Automated Cross-Model Gates: Superpowers → omo-slim Port — Design Spec

**Status:** Draft v2 (post cross-model review)
**Date:** 2026-06-02
**Branch:** `feat/omo-slim-superpowers-gates`
**Base:** superpowers v5.1.0 (`dev`)

---

## 1. Problem & Goal

Two tools, two complementary gaps:

- **omo-slim (OpenCode plugin)** provides excellent *orchestration* — a scheduler-first orchestrator that plans, dispatches specialists as background tasks, and reconciles results. It is methodology-**agnostic**: it enforces dispatch/scheduling discipline, not engineering discipline. It does not enforce TDD, plan gating, or honest verification.
- **superpowers (skills framework)** provides excellent *methodology* — brainstorm → spec → plan → execute → review → verify, with hard gates. But its gates are **human-in-the-loop** (and, mechanically, prose-only — see Principle 3), which is too heavy for fire-and-iterate automated work.

**Goal:** Port superpowers' gate *topology* onto omo-slim as **automated, cross-model gates** — keeping one human *phase* (intent), automating the rest via omo's specialist agents. Cross-model review replaces human review where ground truth exists. Delivered in two phases: **v0** (prose-only, instrumented, runnable now) and **v1** (targeted enforcement hooks, built only where v0 shows prose leaks) — see §4.

**Non-goal:** Forking omo. omo-slim needs no fork — every agent prompt is overridable/appendable via config, custom agents are config, and enforcement ships as a *separate* companion plugin (see §7). The only fork is superpowers itself (this repo), split into a portable **disposition layer** (skills/prompts) and an opencode-local **enforcement layer** (v1 plugin).

---

## 2. Design Principles (load-bearing)

1. **Independence is the point of review, and it is multi-dimensional.** A reviewer adds value only if it differs from the author. Necessary floor: **reviewer model ≠ implementer model** (every tier, including the cheap one). But model-difference is *not sufficient* — independence also requires: the reviewer sees the **artifact**, not the author's reasoning trace or summary-as-authoritative; does not see prior reviewers' verdicts; shares no scratchpad. (Sharpened by cross-model review — App B/I4.)
2. **Fresh context, artifact + goal only.** Reviewers receive the artifact (spec/plan file, or git SHA range) + the review goal — **never the orchestrator's reasoning trace**. (superpowers already does this; `requesting-code-review/SKILL.md:8`.)
3. **Mechanism > prose for *guarantees* — but prose holds when a human enforces it.** Prose sets disposition; it cannot *guarantee* behavior alone. superpowers proves this by counterexample: it ships **zero enforcement hooks** — one `SessionStart` context-injection hook only (`hooks/hooks.json`); every gate (HARD-GATE, Iron Law, review-after-each-task) is prose, enforced by the **human watching each gate**. Automate (remove the human) and prose gates lose their enforcer. So reliability-critical gates need **mechanism** *in the automated case* — but v0 ships prose-only to **measure** where prose actually leaks once the human is gone (§4, §5.7); v1 adds hooks only there.
4. **Observable triggers, not self-assessment.** Never trigger on an internal feeling ("if struggling"). Trigger on observable, artifact-anchored events ("edited a file not in the plan", "test failed"). Counting belongs in mechanism, not prose — agents cannot reliably track their own history across turns.
5. **Escalation ladder, cost scales with difficulty.** mechanical (baseline health) → cheap cross-model reviewer → oracle (holistic) → council (high-stakes, rare).
6. **Ground truth before judgment — and tests are baseline health, not proof of correctness.** Tests/build prove only *encoded expectations*, not correctness; the mechanical gate is a **baseline-health screen**, not a correctness oracle. Plan/spec review (no ground truth yet) is low-value as an automated gate (superpowers' 5×5 found same-model plan/spec review = ~25 min, zero gain, v5.0.6); code review (real diff + passing tests) is high-value. Consequence: because mechanical checks are only baseline health, the per-task cheap reviewer carries real weight, and the **holistic oracle review** is where deep correctness/architecture is actually caught.
7. **One human *phase*, at intent.** Automated review verifies correctness-against-spec; it cannot verify *intent*. Keep the human at the intent/spec boundary — this is one *phase* (it may contain several approvals: design, then spec), not one literal click. Everything downstream automates.

> **Caveat on Principle 6:** superpowers tested only *same-model* review. Cross-model review (different provider) is the untested variable and the core bet of this design. We **implement it regardless**; the 5×5 measurement (§10) gates calling this fork **upstream-merge-worthy**, not building it. (App B is first evidence the bet pays: a cold GPT-5.5 review of *this spec* found real bugs.)

---

## 3. Target Architecture — Gate Topology

| Stage | Gate type | Enforced form (v1) | Human? |
|-------|-----------|--------------------|--------|
| Spec / intent | judgment | brainstorming skill (interactive) + on-demand oracle/council | **Yes** (only phase) |
| Plan | judgment | inline self-review (cross-model plan review deferred — §5.2) | No |
| Per-task execution | mechanical + light judgment | tests/build (baseline health) + **cheap cross-model reviewer** | No |
| Whole-impl review | judgment | **oracle** holistic review (cross-model) | No |
| High-stakes review | judgment | **council**, **human-summoned** (no fuzzy auto-trigger) | No |
| Completion | mechanical | verification: fresh evidence; verify agent via diff, not self-report | No |

> The "enforced form" column is the **v1** target. In **v0** every mechanical/enforced row is **prose-enforced + instrumented** (§4, §5.7); v1 hardens only the rows v0 shows leaking.

Author/reviewer model separation (ideal = all three differ):

```
implementer (fixer)   →  model A   (e.g. kimi-for-coding)
cheap per-task review →  model B   (≠ A; e.g. gpt-5.4-mini or glm)
oracle holistic       →  model C   (strong; e.g. gpt-5.5)
council               →  diverse multi-provider panel
```

Hard floor: **B ≠ A**. C ≠ A also desirable. B vs C least important.

---

## 4. Delivery Phasing: v0 (prose, measured) → v1 (targeted enforcement)

**v0 — prose-only, instrumented.** Every gate is enforced with the strongest superpowers prose (Iron Law, HARD-GATE), **no enforcement hooks.** Rationale:
- **Zero plugin-code friction** — v0 is pure config + skills + prompt files, runnable immediately. (We have not even confirmed multi-plugin hook coexistence yet — §10 open #1.)
- **It tests the central prediction** — *does prose enforcement degrade once the human enforcer is removed?* — rather than assuming it. Faithful to superpowers' own method: measure before adding mechanism.
- **Observed leaks aim v1 precisely** — build hooks only where prose actually fails; no gold-plating.
- **Buys time** to learn the opencode hook API safely.

v0 is an **experiment, not a product.** Its deliverable is a measured list of which gates leak under automation. To be informative it requires (§5.7): (1) failure *detection* without enforcement (log-only passive hook, or disciplined transcript review); (2) **pre-registered** observable failure criteria; (3) the strongest prose, not watered-down.

**v1 — targeted enforcement.** Adds the gate state machine + hooks (§5.6), shaped by the enforcement critique (App B) — but only for gates v0 shows prose cannot hold. v1 is also the upstream-merge candidate's mechanism layer.

**Why the layering is clean:** the **disposition layer (skills/prompts) is portable superpowers**; the **enforcement layer (hooks) is inherently opencode-specific** — there is no portable hook API across harnesses, which is *why* upstream stays prose-only. v0 = the portable layer alone; v1 = opencode-local enforcement on top.

---

## 5. Component Specs

### 5.1 brainstorming (spec / intent gate) — port, keep human

**Source:** `skills/brainstorming/SKILL.md` (v5.1.0). Deeply human-entangled *by design* (intent capture): `<HARD-GATE>`, per-section approval, spec-review gate, one-question-at-a-time.

**Port changes (minimal — cheapest skill to port):**
1. **Keep all human gates.** This is the one human *phase* (Principle 7).
2. **Keep one-question-at-a-time.** Do **not** batch — wall-of-text overwhelms humans. (Round-trips reduced by item 3, not batching.)
3. **Standing affordance:** tell the user once that at any decision they may say "ask oracle" / "ask council"; agent dispatches on demand. Zero routine overhead; self-throttling on cost.
4. **Light low-confidence offer (calibration-gap safety net):** the agent may *volunteer* the option **only** when it genuinely has low confidence or sees 2+ viable approaches it can't rank — one line, advisory, not a gate. Asymmetric cost → bias to offer, keep rare.

**Boundaries:** dispatch passes the **specific decision + design-doc-so-far**, not session history. oracle/council are **advisory**; the human holds the HARD-GATE.

Inline self-review (v5.0.6 placeholder/consistency/scope/ambiguity) stays inline.

### 5.2 writing-plans (plan gate) — port, shallow changes

**Source:** `skills/writing-plans/SKILL.md` (v5.1.0). Shallow entanglement: only the "which execution mode?" question; no forced human plan approval.

**Port changes:**
1. **Default the execution-mode question** → subagent-driven (= omo orchestrator dispatching the implementer per task). No human prompt in automated mode.
2. **Enrich the plan schema** (App B/I2): each task must declare **allowed files/globs**, **required verification commands**, and a **task ID**. The divergence rule (§5.6) and verification allowlist (§5.6) read this.
3. **Defer plan-level cross-model oracle review** (App B/M1, Principle 6): it is ground-truth-free and YAGNI for build-1. v0 uses **inline self-review only** for plans; cross-model plan review enters only if the 5×5 regression shows a lift.
4. Keep inline self-review + no-placeholder / bite-sized-task structure unchanged.

### 5.3 Code review — split routing by invocation point

**Source:** `skills/requesting-code-review/` + `skills/subagent-driven-development/` (v5.1.0).

**Native review topology (replaces dropped SDD — App B/I5):** since SDD is dropped (§12) but we rely on its review structure, encode the sequence explicitly in the orchestrator flow / plan output — do **not** assume SDD's graph:
- per task: `implement → mechanical baseline-health check → cheap cross-model review`
- whole implementation: `oracle holistic review`

Routing by invocation point — **do not blanket-route to oracle:**

| Review | Frequency | Route to | Rationale |
|--------|-----------|----------|-----------|
| spec-compliance (per task) | high | **cheap reviewer** (§5.4) | scoped diff, light screen |
| code-quality (per task) | high | **cheap reviewer** (§5.4) | scoped diff, light screen |
| final / whole implementation | low | **oracle** (cross-model) | integration + architecture per-task tests can't see |
| high-stakes merge | rare, **human-summoned** | **council** | multi-model; no fuzzy auto-trigger (App B/M2) |

**Why cheap is acceptable per task:** the mechanical check is **baseline health** (not correctness — Principle 6), so the per-task reviewer adds *plan-divergence + obvious-smell* screening; deep correctness/architecture is deferred to the oracle holistic pass.

**Port change:** parameterize the reviewer dispatch target by invocation point. Reuse `code-reviewer.md` body; change only the dispatch target + model. Context isolation, `Ready to merge? Yes/No/With fixes` verdict, and severity calibration are already correct.

### 5.4 Custom cheap reviewer agent

A new omo custom agent (config; §7). Provides a **model slot distinct from both implementer and oracle**.

**Construction:** oracle-shaped *wrapper*, superpowers-sourced *content*, tighter *rails*.
- **Copy from oracle** (`ORACLE_PROMPT`, `index.js:19706`): Role/Capabilities/Behavior/Constraints structure, READ-ONLY advisor framing, `READONLY_FILE_OPERATIONS_RULES`, point-to-file:line, concise style.
- **Do NOT copy oracle's scope.** Strip high-IQ debugging / architecture / debugger-of-last-resort / propose-architectural-solutions. On a cheap model that is noise + wrong granularity.
- **Pull review content** (checklist, calibration, output) from `code-quality-reviewer-prompt.md` + `spec-reviewer-prompt.md` — already scoped/calibrated for per-task.
- **More prescriptive than oracle** — explicit checklist (plan-divergence? obvious bugs? test gaps? smells?), not "use your judgment." Cheap models follow checklists better than they exercise taste (Principle 4 applied to the reviewer).
- **Scope-boundary line:** *"Screen this task's diff against its spec/plan. Flag divergence, obvious bugs, test gaps. Do NOT propose architecture changes or refactors — defer to oracle's holistic review."* Mirror in the agent `description` for correct routing.
- **Independence enforcement** (App B/I4): the prompt must (a) treat the diff/artifact as authoritative, **not** the implementer's summary; (b) not include prior reviewers' verdicts; (c) not share the implementer's context. Model ≠ implementer is necessary, not sufficient.

**Model:** must be **≠ implementer (fixer)**. In the kimi preset (fixer = `kimi-for-coding`), use `gpt-5.4-mini` or `glm` (cross-provider = max decorrelation, still cheap). **Trap:** "different from oracle" is *not* the rule — picking the implementer's model would satisfy "≠ oracle" but violate "≠ implementer."

### 5.5 Verification gate — v0 prose, v1 hook

**Source:** `skills/verification-before-completion/SKILL.md` (v5.1.0) — already pure prose discipline (Iron Law), zero human gate.

- **v0 (prose):** port the skill as-is; strongest patterns retained. Enforced by disposition only, and **instrumented** (§5.7) to detect when the orchestrator/fixer claims done without fresh evidence.
- **v1 (hook):** make it a guarantee. **Gate clamps finalize/commit/PR only — verification commands and repair edits stay allowed** (App B/C2: blocking all writer/terminal actions would deadlock the agent that needs them to verify and fix). Verify the implementer via `git diff` + re-run, **never** the self-reported `<verification>` block (closes the Fixer hole, `index.js:19566`). A pure-text "done" with no terminal action ships nothing (low-harm); gate the **observable terminal actions** + inject a correction via `experimental.text.complete`.

### 5.6 Gate state machine + companion plugin (v1)

Cross-model **review** gates were left to orchestrator dispatch = orchestrator discretion — the exact thing §9 forbids (App B/C1, the review's top finding). v1 fixes it with an explicit **gate state machine**:

```
per task:  planned → implemented → mech-verified → cheap-reviewed → accepted
overall:   all tasks accepted → whole-diff-verified → oracle-reviewed → final
```

Progress is blocked until each verdict is recorded. Lives in a **separate OpenCode plugin** (`superpowers-gates`) in the `plugin` array alongside omo (no omo fork; plugins coexist). Hooks:

- `tool.execute.before` — divergence rule (edit target ∉ plan's allowed files → block + escalate **"revise the plan first"**, App B/I2; never a silent workaround or overbroad allowlist); block *finalize* (not work) when state unmet.
- `tool.execute.after` — record verification runs + exit codes; verify subagent via diff.
- `permission.ask` — hard-deny commit/PR/finalize when state unmet.
- `experimental.chat.system.transform` — inject gated-mode / cost-override (§8).
- `command.execute.before` — slash-command entry (§9).

**State must survive parallelism** (App B/C3): omo is parallel-background-first, so a per-session flag collapses. Track **per-lane/task** state + a **working-tree fingerprint** (tracked-diff hash + staged + untracked + the verification command & its output) — not just a commit SHA, else a stale test pass "verifies" the wrong diff.

**Verification-command allowlist** (App B/I1): the gate accepts only allowlisted real commands (from the plan schema, §5.2); otherwise `true` / `echo ok` / partial tests game it.

All hooks are already exercised by omo (`index.js`~34401-34492) → proven on this runtime. Open: multi-plugin coexistence (§10 open #1).

### 5.7 v0 instrumentation (makes v0 an experiment)

- **Detector (observe-only, non-blocking).** A log-only `tool.execute.after` handler recording gate-relevant events: review dispatched? test/build run before a "done" claim? edit target ∈ plan files? gate verdict present before progress? Trivial (no logic, no blocking, no deadlock), and doubles as the opencode-hook learning vehicle (§4). Fallback: manual transcript review of the first N runs.
- **Pre-registered failure criteria** (define *before* running): (1) completion claimed with unrun/failing tests; (2) review dispatch skipped; (3) file edited outside plan without flag; (4) progress past a gate with no recorded verdict; (5) orchestrator shortcut on cost. Count occurrences per run.
- **Output:** per-gate leak rate → sizes v1's hook scope (and provides the prose-vs-hook evidence).

---

## 6. Agent & Model Assignments (kimi preset example)

| Role | Agent | Model (constraint) |
|------|-------|--------------------|
| Orchestrator | orchestrator | strong all-rounder (gpt-5.5 / opus) |
| Implementer | fixer | model A (kimi-for-coding) |
| Per-task reviewer | **new cheap reviewer** | model B ≠ A (gpt-5.4-mini / glm) |
| Holistic reviewer / advisor | oracle | model C strong (gpt-5.5) |
| High-stakes panel | council | diverse multi-provider |
| Research | librarian / explorer | cheap |

Concrete models are config; the **constraints** (B ≠ A; ideally A, B, C all differ) are the spec. **Model inequality must be enforceable across presets** (App B assumption) — verify when wiring.

---

## 7. omo-slim Integration Mechanics (verified against `oh-my-opencode-slim@2.0.0-beta.13`)

- **Prompt override/append is file-based** — prompts dir `<configDir>/oh-my-opencode-slim/`: `<agent>.md` **replaces** the base prompt, `<agent>_append.md` **appends** (`index.js:18827-18828`, `readFirstPrompt`); `agents.<name>.prompt` in JSON also works. This is how §5.4 (reviewer) and §8 (orchestrator override) land — no fork.
- **Custom agents are config** — `agents.<name>` in `oh-my-opencode-slim.json`; generic instantiation confirmed (fallback prompt `"You are the ${name} specialist"`, `index.js`~19804). `agents.reviewer = {model, prompt, mcps, skills}` creates §5.4.
- **One model per agent** — motivates a separate cheap-reviewer agent (§5.4).
- **Council is ephemeral** — `council-manager` `runAgentSession`: create → register → prompt → extract → **cleanup**; councillors do **not** persist. Pass the accumulating design doc as **context** per call; batch related questions. Highest-cost path; not auto-called often.
- **9 agent prompts, one each, no per-model variants** (orchestrator, council, councillor, designer, explorer, fixer, librarian, observer, oracle).
- **Auto-continue** ("4+ todos → enable") runs the gated multi-todo flow unattended — keep it.
- **Hooks via a companion plugin** — multiple plugins coexist in the `plugin` array, each contributing hooks; our enforcement ships separately (§5.6), omo untouched.
- **Pin the version + compat probe** (App B/I6): we depend on beta internals (prompt paths, hook behavior, bundle line numbers). Pin `2.0.0-beta.13`; add a compatibility probe (a smoke test that prompt-override files load, custom agent instantiates, hooks fire) as a *design* element, not just build hygiene — beta drifts.

---

## 8. Cost-bias override (required)

The orchestrator's "Path Selection: optimize quality/speed/**cost**" (`index.js:19097`) biases against the expensive gated flow. Counter: *"The gated flow is mandatory for this path. Do not optimize it away on cost or speed grounds; gates are non-negotiable."* Slot superpowers verification *into* the orchestrator's existing stage-6 "Verify" rather than as a competing lane. **Mechanism:** **v0** = static `<promptsDir>/orchestrator_append.md` (prose); **v1** = dynamic/conditional via the companion plugin's `experimental.chat.system.transform` hook.

---

## 9. Invocation model

Gates must not depend on orchestrator discretion ("decide to invoke") — that reintroduces self-judgment. Acceptable triggers:
- **Explicit slash-command** (user fires the gated flow) — reliable, the v0 default.
- **Hook on task-start** (force the flow above an observable signal) — v1, full automation.

Not acceptable: "orchestrator invokes the planning skill when it thinks the task is complex."

---

## 10. Resolved Details & Open Items

**Resolved (plan against these):**
- **Hook API** — `@opencode-ai/plugin` exposes `tool.execute.before/after`, `permission.ask`, `experimental.chat.system.transform`, `command.execute.before`, `chat.message`; omo registers all (`index.js`~34401-34492) → proven.
- **Custom agents / prompt override** — config + files (§7).
- **`spec-document-reviewer-prompt.md`** — confirmed isolated `[SPEC_FILE_PATH]`, `Approved | Issues Found`.
- **Codex parity** — resolved (Codex bumped to 5.1.0).

**Open (verify during build, not blockers):**
1. **Multi-plugin hook coexistence** — confirm OpenCode runs *all* plugins' handlers per event (our `tool.execute.before` alongside omo's). Near-certain; verify with the v1 no-op probe before gate logic.
2. **Tool-name surface** — reviewer needs the read-only subset (`read`, `grep`, `glob`, `bash` for `git diff`); confirm exact opencode tool IDs + per-agent gating.
3. **5×5 cross-model regression** — **merge-worthiness gate, not a build gate.** Decides upstream-merge-worthiness and whether the plan-level gate stays in the merge candidate. Runs after a working build.

---

## 11. Build Sequence

**v0 (prose, measured) — ship first:**
1. **Prompt-prep pass** — strip vague self-judgment from the 9 omo prompts → observable checkpoints.
2. **Lock this spec.**
3. **Cheap reviewer agent** (§5.4) — config + prompt file (model ≠ fixer).
4. **Port brainstorming + writing-plans** as opencode skills; encode the **native review topology** (§5.3); plan schema with allowed-files + verification commands (§5.2).
5. **Port verification-before-completion** as a prose skill (§5.5 v0).
6. **Cost-override + slash-command** — `orchestrator_append.md` + slash command (§8, §9).
7. **v0 instrumentation** (§5.7) — log-only detector + pre-registered criteria.
8. **Run + measure leaks.** Lean build-1 (App B rec #6): slash command + plan schema + prose verification + final oracle review; per-task cheap review evaluated against leak data.

**v1 (targeted enforcement) — only where v0 leaks:**
9. **Multi-plugin no-op hook probe** (§10 open #1) — learn the API.
10. **Companion plugin + gate state machine** (§5.6): verification hook (finalize-clamp, diff-verify, command allowlist, working-tree fingerprint, per-lane state), divergence enforcement.
11. **5×5 cross-model regression** (§10) — merge-worthiness, after a working build.

Build hooks (10) only for the gates step 8 proves prose cannot hold.

---

## 12. Out of Scope / Dropped

- **No omo fork** (prompt override + custom agents + companion plugin suffice).
- **Dropped superpowers skills** (redundant with omo orchestration): `dispatching-parallel-agents`, `subagent-driven-development`, `executing-plans` — but **re-encode SDD's review topology natively** (§5.3), don't silently assume it.
- **Meta skills dropped:** `using-superpowers`, `writing-skills`, `using-git-worktrees`.
- **Named-agent personas / lore.** Even superpowers removed its one named agent in v5.1.0 for generic dispatch + template. Functional names only (`reviewer`), no lore in prompts or AGENTS.md.

---

## Appendix A — Provenance

- omo-slim runtime: `oh-my-opencode-slim@2.0.0-beta.13` (npm `beta`), OpenCode 1.15.13 (`OPENCODE_EXPERIMENTAL_BACKGROUND_SUBAGENTS`).
- superpowers base: v5.1.0 (`dev`); upstream latest = v5.1.0 (2026-04-30), nothing newer. Fork: `JinBa1/superpowers`.
- superpowers enforcement: **prose-only** — single `SessionStart` hook (`hooks/hooks.json`), context injection, no gate enforcement.
- `index.js` line numbers refer to the beta bundle; subject to drift (see §7 pin + probe).

## Appendix B — Cross-model review (GPT-5.5 via Codex): findings & disposition

This spec was reviewed cold by GPT-5.5 (different model, artifact-only context) — an unofficial run of the §5.3 reviewer pattern. It independently surfaced our known risks **and** new ones, including a missing backbone (gate state machine) and real bugs (verification deadlock, parallel gate state). **Not a rubber stamp** — first evidence the cross-model bet pays (provenance for §10's merge-worthiness gate).

| # | Finding | Disposition |
|---|---------|-------------|
| C1 | Review gates not mechanically enforced (left to orchestrator discretion) | **Accept** → gate state machine (§5.6) |
| C2 | Verification hook can't block text claims; blocking all writer/terminal actions deadlocks | **Accept (nuanced)** → clamp finalize only, verification/repair allowed; gate terminal actions not text (§5.5) |
| C3 | Gate state too weak for parallel/background | **Accept** → per-lane state + working-tree fingerprint (§5.6) |
| I1 | "Verification command" undefined → gameable | **Accept** → allowlist from plan schema (§5.6, §5.2) |
| I2 | Plan lacks allowed-file list + divergence override | **Accept** → plan schema + "revise plan first" (§5.2, §5.6) |
| I3 | "Mechanical = correctness" overstates (tests = encoded expectations) | **Accept** → Principle 6 reframed to baseline health |
| I4 | Independence reduced to model≠implementer | **Partial** → already had context isolation (Principle 2); added no-summary / no-prior-verdict (§5.4, Principle 1) |
| I5 | Drops SDD but relies on its review topology | **Accept** → native topology defined (§5.3) |
| I6 | Depends on beta internals (fragile) | **Accept** → pin + compat probe as design (§7) |
| M1 | Plan-level oracle review YAGNI for build-1 | **Accept** → deferred (§5.2) |
| M2 | High-stakes review has no observable trigger | **Accept** → human-summoned only (§5.3) |
| M3 | "One human gate" muddied by multiple approvals | **Accept** → "one human *phase*" (Principle 7) |
