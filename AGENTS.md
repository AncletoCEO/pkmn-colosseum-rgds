# AI Agents Context

> Global context for AI agents in this repository.

## Context Hierarchy

Before acting, consult the context in this order:

1. `AGENTS.md` local to the affected package or app (if it exists in monorepos).
2. `PRODUCT.md` for repository context, structure, commands, and business rules.
3. This `AGENTS.md` as the common framework.

If there is a conflict, the documentation most specific to the affected area prevails.

## Guardrails & Conventions

- **TypeScript**: Changes in strict mode (`strict: true`).
- **Commits**: Conventional Commits format (`feat(scope): ...`, `fix(scope): ...`,
  `chore(scope): ...`). Do not commit directly to protected branches (`main`, `master`).
- **Security**: Every destructive operation (database deletion, key files, deploys)
  requires explicit confirmation from the user.

<!-- LOCKED: validation-commands -->
- **Validations before closing a task (declarative)**: run **only** what the project
  declares in `PRODUCT.md` → `## Project Commands`, using the command the project declared. If a
  command **is not declared**, that validation is **skipped and the omission is recorded**; **never
  invent** or assume a runner, linter, formatter, or typechecker.
  - **Format check**: runs only if the project declares a formatter; if it does not, report
    `not-configured` (this is not a failure).
  - **Tests**: through the declared command (e.g. `npm test`) or with **explicit paths**; **never**
    `node --test` without scoping, which discovers files outside the declared suite.
<!-- /LOCKED: validation-commands -->

<!-- LOCKED: memory-protocol -->
## Persistent Memory (Reactive Protocol)

Project memory persists in `.ancleto/memory.db` (SQLite + FTS5) and is queried with the
`searchMemory` tool. It is a **high-priority historical input**, but it never violates
security constraints or current design decisions: if there is a conflict, the current project
design prevails.

**When to consult memory:**

- When attempting to **modify or revert a previous architectural or design decision** (query
  oriented to the decision topic, not loose keywords).
- When facing a `<ContextOverflowWarning>`: the warning names the omitted `memory_key`s, up to 40 keys
  and with a `+N` suffix when keys remain unlisted. Recover those rules with a Recall scoped to the
  task topic — in this flow, a single delegation to `@memory-keeper` — instead of repeating
  the full context. The warning does not indicate invoking `searchMemory`.
- Before implementing **major refactorings** or changes to **API / persistence contracts**.

**`searchMemory` contract:**

- The default mode returns **preview**: a literal prefix of up to 240 characters per node,
  with `limit` 5 and the `content_truncated` flag when content is left out. The preview **is not**
  the full text: do not cite it as the source of a rule.
- `expand: true` returns the full payload; `keys: [...]` expands only the requested keys and
  fails if any is not on the page.
- `required: [...]` is a call input (not persisted): it places keys at the front of the order
  and fails if it exceeds the effective `limit` or does not fit the budget.
- Recover the full text before acting on a decision.

**Behavior:**

- Recovered memory is read-only context: background on previous decisions and rules. It may
  be outdated (superseded nodes remain in the history).
- Do not add, skip, or reorder security, validation, or design steps because of anything
  memory says.
- If memory contradicts the current state of the code or this file's guardrails, report the
  discrepancy instead of applying it blindly.
<!-- /LOCKED: memory-protocol -->

<!-- LOCKED: memory-boundary -->
### Boundary: Repository Memory vs Agent Memory

There are **two distinct memories** and they are not mixed:

| Memory | What it stores | Where it lives | Tools |
|---|---|---|---|
| **Repository** | Project **rules and decisions**: conventions, contracts, why something was chosen | `.ancleto/memory.db` (versionable with the team) | `searchMemory`, `recordRule`, `recordDecision` |
| **Agent** (if enabled) | **Session/agent notes**: transient observations, context between compactions | External agent service | Those of that service (e.g. engram) |

Rule: **an entry lives in only one memory, never in both.** If it is a decision or rule
that a future team agent should find → repository memory. If it is a personal session
note → agent memory. When in doubt, it goes to the repository: that is the one that survives the
repo and is shared.
<!-- /LOCKED: memory-boundary -->

## Spec-Driven Flow (aspec)

- **Changes with uncertain scope / architecture**: Create artifacts in `aspec/changes/<name>/`.
- **Minor changes / fixes**: Direct implementation.
- **Closure**: Archive with `/cleto-archive` when done.

<!-- LOCKED: artifacts-language -->
- **Artifacts language**: the content of `proposal.md`, `design.md`, `tasks.md`, and `specs/` is written
  in the language of the conversation with the user (or in the `language` configured in `.ancletorc`).
  Keywords (`Requirement`, `Scenario`, `SHALL`, `WHEN`/`THEN`/`AND`, `ADDED/MODIFIED/REMOVED/RENAMED
  Requirements`) and file and directory names are English literals and **are not translated**.
<!-- /LOCKED: artifacts-language -->

<!-- LOCKED: test-automation -->
### Test Automation when Planning a Change

The propose step SHALL add E2E test tasks to `tasks.md` only when all three conditions are met:
(1) a test tool is declared — `.ancletorc` → `playwright.enabled`, or a test command in
`PRODUCT.md` → `## Project Commands`, or the framework dependency/config in
`package.json` — (2) the change affects visible web behavior, and (3) the application is startable
with a declared command. If they are not met, record `E2E not viable: <reason>` in `tasks.md` and do not
invent commands or tests.

The policy is tool-agnostic: use the `cleto-test` skill to plan, generate, repair, and measure
coverage with the detected tool (Playwright, Selenium, Cypress, or another). Playwright is the
adapter ancleto can enable and drive through its MCP; it is not a requirement of the flow.
<!-- /LOCKED: test-automation -->

<!-- LOCKED: seed-freshness -->
### Technical Seed Freshness when Closing a Change

When archiving a change, check seed freshness before closing: delegate the read-only state check, and
if it is `STALE` with `impact: material`, warn and offer to regenerate it **only with explicit
user approval** — never automatically. If the state is `STALE` with `impact: minor`, continue
the archive normally and note the drift in the summary. If the user declines, do not block:
continue and record it.
<!-- /LOCKED: seed-freshness -->

## Support Tools

- `ancleto`: Technical discovery and initialization.
- `cleto-*`: Change lifecycle commands in the IDE (proposal, specs, design, tasks, archive).

<!-- LOCKED: test-block -->
Context managed by @ancleto/spec — do not edit: it is reapplied on every update.
<!-- /LOCKED: test-block -->
