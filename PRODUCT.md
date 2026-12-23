# Product Context - [Product Name]

> **This file is EXTENSIBLE and will never be replaced by @ancleto/spec**
>
> Fill in the sections according to your product/project. AI agents read this file to understand product-specific context.

## Project Type

- _Describe: Web App, REST API, Library, Monorepo, etc._

---

## Tech Stack

- **Runtime**: Node.js >=24.x
- **Language**: TypeScript
- **Framework**: _(e.g., Next.js / Express / React / NestJS)_
- **Testing**: _(e.g., Node Test Runner / Vitest / Jest)_
- **Infra / CI/CD**: _(e.g., GitHub Actions / AWS / Docker)_

---

## AI Memory (.ancleto/memory.db)

- **Repository App ID**: ancleto.[Product Name]
- **Scope**: `project:[Product Name]`

> Usage and recovery contract: see the `LOCKED: memory-protocol` block in `AGENTS.md`. Memory lives in `.ancleto/memory.db` (SQLite + FTS5) and never leaves the repo.

---

## Azure DevOps (Optional)

_Fill in ONLY if this project uses Azure DevOps for Work Items._

- **Organization URL**: https://dev.azure.com/your-org
- **Team Project**: YourProject

**Work item fetch command (single-line CLI execution):**

```bash
ORG=$(grep -Eim1 '\*\*(Organization URL|Organization)\*\*:' PRODUCT.md | grep -oE 'https?://[^ `"]+') && \
az boards work-item show --id <id> --org "$ORG" --expand none --fields System.Id,System.Title,System.WorkItemType,System.TeamProject,System.State,System.Description,Microsoft.VSTS.Common.AcceptanceCriteria \
 | sed 's/\\r\\n/\n/g; s/\\n/\n/g; s/<[^>]*>//g; s/&nbsp;/ /g; s/&quot;/"/g; s/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g' \
 | fold -s -w 200
```

- **Required inputs**: `id` + `org` (read from the `Organization URL` field by `grep`). Do not pass
  `--project` (it fails).
- `--expand none --fields` is mandatory (the default `--expand all` brings the full work item).
- `sed` + `fold` are not cosmetic: `System.Description` arrives as a single HTML line of up to
  70k chars and the runtime truncates at 2k without them.
- Setup: `az extension add --name azure-devops`; `az login` is enough.

---

## Project Structure

```text
src/
  components/
  features/
  services/
aspec/
  config.yaml
  changes/
```

---

## Critical Files & Guardrails

**Take special care when modifying:**

- Core business logic in `src/core/`
- Infrastructure definitions & Environment variables

**Avoid:**

- Uncommunicated breaking changes in public APIs
- Adding external dependencies without checking existing ones

---

## Project Commands

- `npm run dev` → Development server
- `npm test` → Run tests
- `npm run build` → Production build
- `npm run lint` → Linter

<!-- LOCKED: test-block -->
Context managed by @ancleto/spec — do not edit: it is reapplied on every update.
<!-- /LOCKED: test-block -->
