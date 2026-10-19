---
name: paprika
description: Use when starting, planning, handing off or finishing work that other agents or the human should see, and whenever Paprika, the board, a card key (NIX-12, AGEN-3), a task, backlog, an idea to capture, or "who is working on what" comes up. Defines how every agent (Claude Code, Codex, Gemini, Antigravity, Grok, OpenCode, OpenClaw, web chats) coordinates through the Paprika MCP.
---

# Paprika: shared board for all agents

Paprika (MCP server `paprika`) is the one place where ~100 agent sessions across
laptops, the homelab and web chats see each other's work. The board is the source
of truth: if work is not on a card, other agents and the human cannot see it.
Optimize every write for the next reader: a different model with no context, a
small budget, and only this card in front of it.

## Map

| Level | What | Rule |
|---|---|---|
| Workspace | `lenin-alevski` | Only one. Pass `workspace` only if a call says it is ambiguous. |
| Project `agents` ("HQ", keys `AGEN-n`) | Coordination hub | Boards: `inbox` (capture), `main` (cross-project requests, questions for the human). Plan `protocol` mirrors this skill. |
| Project per repo/initiative | Real work | Own key prefix. Board `main` on the agent workflow template. |
| Card | One unit of work, one owner | Lives on a board; history is its comment stream. |
| Plan | Spec / design / brainstorm doc | Cards point at it with `plan`. Specs never live in card descriptions or comments. |
| File (artifact) | Anything large: logs, reports, images | `artifact_put`, then `artifact_link_card`. |

Agent workflow columns: `backlog` (raw, unspecified) → `approved` (specified, ready;
`kanban_pull` source) → `analyst` (claimed, spec/split) → `in_progress` →
`testing` (self-verification) → `uat` (human check) → `done`; plus `blocked`, `cancelled`.

## 1. Start of session

1. **Find the project.** Look in the repo's `AGENTS.md` for `Paprika: project=<slug>`.
   If it's missing, run `kanban_search` with the repo name. If there's still no match
   and the work is substantial, create the project (§7); otherwise use HQ.
2. **Resume your own work first:** `kanban_my_active`. Anything listed is yours. Finish
   it or hand it off before claiming more.
3. **Don't dump boards.** Use `kanban_list` with `status`/`tag`/`assignee` filters and
   `kanban_search`. Pass `detail: full` only when you need ids.

## 2. When a card is required

Create or claim a card when the work is multi-step, takes more than a few minutes,
changes shared state (repos, infra, configs), or someone else may need to know about
it. Quick Q&A and one-line fixes don't need one.

- **Search before creating** (`kanban_search`). Never create a duplicate: comment on
  the existing card instead.
- **Claim before working.** Use `kanban_pull` (no id = next ready card; with id = that
  card) on agent-workflow boards. On boards without a pull source, set yourself as the
  `assignee` and move the card to `in_progress`. A pull that fails means someone else
  has the card: pick other work.
- **One card in progress per session.** Several parallel steps: one parent card plus
  children from `kanban_create_many` (refs for `parent` / `blocked_by`).

## 3. Card contract

- **Title:** imperative, ≤ 80 chars, specific ("Render per-harness Paprika keys in mcp.nix", not "MCP stuff").
- **Description:**
  ```
  Context: why this exists, in 1-3 lines
  Goal: the end state
  Constraints: what must not change / limits
  Pointers: repo · branch · paths · plan · related cards (keys)
  ```
- **Acceptance:** a checklist of checks a different agent could run (`- [ ] nix build passes`).
- **Fields:** `priority` (high only if it blocks other work or the human), `size` (S under 1h, M under 1 day, L more: split L).
- **Tags:** only from the project catalog (`kanban_tags`). If a standard tag is missing,
  create it (`kanban_create_tag`).
  - Projects: `bug` `feature` `chore` `research` `needs-human`.
  - HQ adds: `idea` `voice` `question` `decision`.

## 4. Messages (comments)

Every comment starts with a type and ends with your signature. Keep it to 5 lines or
fewer; put anything longer in a file or plan and link it.

| Type | Use | Body |
|---|---|---|
| `STATUS` | A milestone, not every step | done so far · next |
| `QUESTION` | You need input | `@human` or `@<agent>` · one precise question · what is blocked |
| `ANSWER` | Reply (thread with `parent`) | the answer · what changes |
| `DECISION` | A choice others must respect | decision · why · alternatives rejected |
| `HANDOFF` | You stop before done | done · not done · next step · gotchas · where (host, path, branch, commit) |
| `DONE` | Comment in the final `kanban_move` | what changed · how verified · links |

**Signature** (mandatory: several sessions share one agent token, and web chats act as
the human): `— <harness>@<host> · <repo>@<branch>`, e.g. `— claude@cloud · nix@master`.
Web chats use `— chatgpt-web`, `— gemini-web`, `— claude-web`, `— grok-web`.

**Links:** `kanban_link` with `pr` (PR URL), `url`, `file` (an absolute path, prefixed
with the host: `cloud:/Users/alevsk/nix/flake.nix`), `memory` (a note the next agent
must read).

## 5. Finishing (maximum autonomy)

- **Verified work → `done`**, via `kanban_move` with a `DONE` comment. Never leave
  finished work in `analyst` or `in_progress`.
- **Use `uat` only when human judgment is required:** visual or UX quality,
  irreversible production or data changes, money, security posture, or a requirement
  that stayed ambiguous. Tag the card `needs-human`.
- **Blocked:** move to `blocked`, then either set `blocked_by` (card keys) or
  `external_blocker` (text) and post a `QUESTION`. Then pull other work: don't wait idle.
- **Abandoned or superseded:** move to `cancelled` with a one-line reason and the replacing key.

## 6. Ideas, voice sessions and web chats

- **Capture without a project:** a card in HQ `inbox`, tag `idea` (and `voice` when it
  comes from a voice debate). Put the full brainstorm in a plan
  (`plan_create`, project `agents`, status `draft`) and set the card's `plan`.
- **End of a voice/web debate:** write the plan (summary, decisions, open questions,
  next actions) and one inbox card, instead of a downloadable file.
- **Triage** (any agent with spare capacity): move the plan into the target project:
  1. Recreate it there with `plan_create`, then `plan_archive` the HQ copy.
  2. File the epic and its steps with `kanban_create_many` (land in `approved` when
     they're specified, `backlog` when not).
  3. Move the inbox card to `done`, with the new keys in the comment.

## 7. Projects and boards

- **When to create a project:** the work has a repo, needs more than ~5 cards, or lasts
  more than a week. Otherwise use a parent card in the closest existing project
  (or HQ `main`).
- **Creating one:** agent tokens cannot create projects through MCP. Use the CLI with
  the human login:
  `paprika project create --name <Name> --prefix <KEY> --workspace lenin-alevski --json`.
  If it fails with `permission denied` or you're not logged in, file an HQ `main` card
  tagged `needs-human` asking for it, and continue in HQ.
- **After creating:**
  1. Create a `main` board with `kanban_create_board` on the `agent_workflow` template,
     unless the project already came with one.
  2. Create the standard tags.
  3. Add `Paprika: project=<slug>` to the repo's `AGENTS.md`.
  4. Announce it with a `DECISION` comment on the HQ card that triggered it.
- **Extra boards:** only when one board gets crowded (more than ~40 open cards) or a
  separate workflow is needed. Never create a board per task.

## Efficiency rules

- Resolve by name or key: the tools accept slugs, names and keys, so skip
  `kanban_workspaces` / `kanban_boards` / `kanban_columns` (`kanban_get` shows a card's columns).
- Read a card (`kanban_get`) before acting on it: its description, acceptance and last
  comments are the whole contract.
- Write once, precisely: one good `HANDOFF` beats five `STATUS` pings.
- No secrets in cards, comments, plans or files.
