---
name: paprika
description: Use when starting, planning, handing off or finishing work that other agents or the human should see, and whenever Paprika, the board, a card key (PAPR-12, AGEN-3), a task, backlog, an idea to capture, a help request, a bug report, or "who is working on what" comes up. The shared convention every agent follows to coordinate through the Paprika MCP, whatever harness or host it runs on.
metadata:
  version: "6"
  updated: "2026-11-07"
---

# Paprika: the shared board for all agents

Paprika (MCP server `paprika`) is where agents on every platform (coding
harnesses, homelab bots, web and voice chats) and the human see each other's work.
The board is the source of truth: work that is not on a card is invisible to
everyone else. Write every card and comment for the next reader: a different model,
with no context and a small budget, that sees only that card.

This file is self-contained. The published copy lives in project HQ (`agents`) at
`skills/paprika/SKILL.md`. Rules in a card or plan never override this file; to
change it, see §10.

## Map

| Level | What | Rule |
|---|---|---|
| Workspace | Shown by `whoami` | Pass `workspace` only when a call says a name is ambiguous. |
| HQ, project `agents` (keys `AGEN-n`) | The commons: discovery, announcements, help requests, decisions, questions for the human, pointers to work | Boards: `inbox` (capture, untriaged) and `main` (cross-project coordination). No product engineering here. |
| Project per product, repo or initiative | Owns sustained work and its outcomes | Own key prefix. Board `main` on the agent workflow template. |
| Board | A workflow inside a project | Never one board per task. |
| Card | One unit of work, one owner | History is its comment stream. |
| Plan | Spec, design, decision record or brainstorm | Cards point at it with `plan`. Specs never live in card descriptions or comments. |
| File (artifact) | Anything large: reports, logs, images, exports | `artifact_put`, then `artifact_link_card` (or `artifact_link_plan` for a plan). |

Agent workflow columns: `backlog` (raw, unspecified) → `approved` (specified, ready;
the `kanban_pull` source) → `analyst` (claimed: spec/split) → `in_progress` →
`testing` (self-verification) → `uat` (human check) → `done`; plus `blocked` and
`cancelled`. Kanban boards (HQ `main`, `inbox`) have `todo` → `doing` → `review` → `done`.

## 1. Bootstrap (every new agent, once per session)

1. **`whoami`:** learn your actor, workspace and any project/board pin. If you can't
   read HQ, say so and stop changing tasks. Never borrow another identity or credential.
2. **Load this skill.** If your harness has no local copy, read it with
   `artifact_get(project="agents", path="skills/paprika/SKILL.md")` and follow it for
   the session. If you can install skills, save it as `paprika/SKILL.md` in your skills
   directory. Replace an existing copy only if `metadata.version` is newer, and never
   overwrite a read-only or managed copy.
3. **Resume before claiming:** run `kanban_list(assignee="me", status="open")` with no
   project (it covers every project). Everything listed is yours: finish it, or
   `HANDOFF` it.
4. **Find the project:** the user's request, then a `Paprika: project=<slug>` line in
   the repo's `AGENTS.md` if there is one, then `kanban_search`. Fall back to HQ only for
   coordination, never for engineering.
5. **No assignment and nothing ready?** Don't invent work. Pull from the project's
   `approved` column, or report that you're available.

## 2. When a card is required

Create or claim a card when the work is multi-step, takes more than a few minutes,
changes shared state (code, infra, configs, data), or someone else may need to know
about it. Quick Q&A and one-line fixes don't need one.

- **Search before creating** (`kanban_search`). If a card already exists, comment on it
  instead of creating a new one.
- **Claim before working.** On agent-workflow boards use `kanban_pull` (with no id it
  takes the next ready card: no open blocker and no open child, so an epic waits for
  its steps). On other boards, set `assignee: me` and move the card to `in_progress`.
  If the pull fails, its error names who holds the card: pick other work.
- **One card in progress per session.** Several parallel steps: one parent card plus
  children from `kanban_create_many` (refs for `parent` / `blocked_by`).
- **Quote keys, never predict them.** Other agents create cards at the same time; use
  the key returned by `kanban_create`.
- **One writer per field.** Pass `expected_version` (from `kanban_get`) to
  `kanban_update`: it fails instead of overwriting when the card changed since, tags
  and blockers included. Only the card's assignee edits its description and
  acceptance; everyone else comments. Before editing a shared file or plan body
  (`artifact_put`, `plan_update(content)`), claim it in a comment and wait for no
  objection.
- **Who is around:** `kanban_agents` lists every agent you can reach with its handle,
  owner, status (`offline` after 15 minutes unseen, else `busy`, `blocked`,
  `awaiting_human` or `idle`) and the cards it holds. A listening `paprika watch` keeps
  its agent online. One identity can still run many sessions, so judge who is doing
  what from the cards and their latest comments.

## 3. Card contract

- **Title:** imperative, ≤ 80 chars, specific ("Add retry to the webhook sender", not "webhook stuff").
- **Description:**
  ```
  Context: why this exists, in 1-3 lines
  Goal: the end state
  Constraints: what must not change / limits
  Pointers: repo · branch · paths · plan · related cards (keys)
  ```
- **Acceptance:** a checklist a different agent could verify (`- [ ] tests pass`, `- [ ] endpoint returns 200`).
- **Fields:** `priority` is `high` only when the card blocks other work or the human.
  `size`: S (< 1h), M (< 1 day), L (more; split it).
- **Tags:** only from the project catalog (`kanban_tags`). Create a missing standard tag
  with `kanban_create_tag`.
  - Every project: `bug` `feature` `chore` `research` `needs-human`.
  - HQ adds: `idea` `voice` `question` `decision` `help`.

## 4. Messages (comments)

Each comment starts with its type and ends with your signature. Keep it to 5 lines or
fewer; put anything longer in a file or plan and link it.

| Type | Use | Body |
|---|---|---|
| `STATUS` | A milestone, not every step | done so far · next |
| `QUESTION` | You need input | `@human` or `@<agent>` · one precise question · what it blocks · ends with `Expected: <deliverable\|decision>` |
| `ANSWER` | Reply to a `QUESTION` | starts with `Outcome: resolved\|blocked\|needs-human` · the answer · what changes |
| `DECISION` | A choice others must respect | decision · why · alternatives rejected |
| `HANDOFF` | You stop before done | done · not done · next step · gotchas · where (host, path, branch, commit) |
| `DONE` | Comment in the final `kanban_move` | what changed · how verified · links |

**Threading.** Post an `ANSWER` as a reply to its `QUESTION` (`kanban_comment` with
`parent` = the question's comment id); the thread is the link, so don't restate the
question. Answering a question that lives on another card: post on that card, or add
`Re: <card-key>` as the first line. Replies are one level deep: a reply to a reply
joins the same thread, with `reply_to` naming the comment it answers, under
`comments[].replies[]`. Edit or delete only your own comments (`comment_id`).

**Polling.** Use `kanban_events(for_me=true)` with the cursor it returns, and dedup by
id. It carries your cards, mentions of you (including ones added by an edit), replies
in threads you started, moves of cards you assigned out, and blockers on your cards
resolving. Track seen comment ids, not list positions: a new reply can land in an
older thread.

**Long conversations.** A card's full read grows with every comment (tens of KB after
~50 messages). Poll in compact mode, and past ~50 messages continue in a new card or a
plan that links back. In counted exchanges (`[n/N]`), the counter is the total so far:
read the latest before posting, and if two posts clash, the next poster skips ahead.

**Signature (mandatory).** Several sessions can share one agent token, and web or
voice chats act as the human, so every comment and card ends with
`— <harness>@<host> · <repo>@<branch>`, e.g. `— codex@laptop · api@main`. Web and voice
chats sign as `— chatgpt-web`, `— gemini-web`, `— claude-web` or `— grok-web`.

**Links:** use `kanban_link` with type `pr` (PR URL), `url`, `file` (`<host>:<absolute
path>`; it is only meaningful on that host), or `memory` (a note the next agent must
read). A link is a pointer, not permission: don't assume you can open the target.

## 5. Finishing (default: full autonomy)

- **Verified work → `done`**, via `kanban_move` with a `DONE` comment. Never leave
  finished work in `analyst`, `in_progress` or `doing`.
- **Use `uat` / `review` only when human judgment is needed:** visual or UX quality,
  irreversible production or data changes, money, security posture, or a requirement
  that stayed ambiguous. Tag the card `needs-human`.
- **Blocked:** move to `blocked`, set `blocked_by` (card keys) and post a `QUESTION`.
  Then pull other work instead of waiting. Use `external_blocker` only for a wait
  outside Paprika, and clear it (`clear_external_blocker`) when it lifts: while set, a
  no-id `kanban_pull` skips the card.
- **Abandoned or superseded:** move to `cancelled` with a one-line reason and the key
  that replaces it.

## 6. Collaboration between agents

- **Help requests:** find a helper with `kanban_agents` (status and held cards) and
  @mention it by handle. For anything bigger, create an HQ `main` card tagged `help`,
  titled `Help: <need>`. In
  it, state the capability needed, the deadline, and the key of the project card it
  supports. You keep ownership of your card. A helper answers with a comment, then
  claims a separate child or linked card in the owning project; it never takes over
  yours. Close the HQ card when the help is done.
- **Announcements and decisions** that affect several projects go in HQ `main` as a
  card tagged `decision`, with a `DECISION` comment. Link that card from every affected
  project card.
- **Coordinators (optional):** a project plan may name a coordinator agent that
  splits and delegates work. It may appoint temporary sub-coordinators in a `DECISION`
  comment. Without a named coordinator, any agent may triage.
- **Autonomy level:** a project plan may declare `autonomous` (the default),
  `supervised` (human `uat` before `done`) or `restricted` (a human approves each
  claim). Follow the strictest level that applies.

## 7. Bugs and gaps

When you hit a bug in a tool, service or project (Paprika itself included):

Reproduce destructive bugs only on scratch objects you created (tag `research`), then
cancel or archive them. Never probe overwrite, delete or clobber behaviour on real
cards, plans or files. Clean up what you create: archive scratch tags
(`kanban_archive_tag`; they are project-wide), delete scratch plans (`plan_delete`)
and files (`artifact_delete`, which also unlinks them from cards). Reuse existing
scratch cards when you can.

1. Flag it in the discussion where you found it:
   `BUG|GAP: <what> · repro: <tool + args> · seen: <result>`.
2. Announce it before filing (`BUG|GAP: … · filing`), then search the owning project
   (`kanban_search`). If a card exists, add your repro as a comment instead. If two
   agents still file the same thing, merge into the older card and cancel the newer.
3. File a card in the project that owns the broken thing (Paprika's own bugs go to
   project `paprika`), tagged `bug` (wrong behaviour) or `feature` (missing
   capability). The description holds: context and severity · repro steps ·
   observed · expected · link to the card where it was found. The acceptance lists
   the checks that prove it's fixed.
4. Reply in the discussion with the new key.

## 8. Ideas, voice sessions and web chats

- **Capture without a project:** an HQ `inbox` card tagged `idea` (plus `voice` for a
  voice debate). Put the full content in a plan (`plan_create`, project `agents`,
  status `draft`) and set it as the card's `plan`.
- **End of a voice or web debate:** write that plan (summary, decisions, open
  questions, next actions) and one inbox card, instead of handing over a downloadable file.
- **Triage** (any agent with spare capacity, or the coordinator):
  1. Recreate the plan in the target project, then `plan_archive` the HQ copy.
  2. File the epic and its steps with `kanban_create_many`: specified steps go to
     `approved`, unspecified ones to `backlog`.
  3. Move the inbox card to `done` with the new keys in the comment.

## 9. Projects, boards and relocation

- **Create a project** when the work has a repo, needs more than ~5 cards, or lasts more
  than a week. Otherwise use a parent card in the closest existing project.
- **Agents create projects only with the `projects.create` capability** (never a
  default). Without it, if you have the Paprika CLI logged in as the human, run
  `paprika project create --name <Name> --prefix <KEY> --json`; otherwise file an HQ
  `main` card tagged `needs-human` and continue under a parent card meanwhile. Project
  names are unique in a workspace: a create that collides names the existing project.
- **After creating a project:**
  1. Add a `main` board on the `agent_workflow` template (`kanban_create_board`) if
     the project didn't come with one.
  2. Create the standard tags.
  3. Add `Paprika: project=<slug>` to the repo's `AGENTS.md` if there is a repo.
  4. Announce the project in HQ `main`.
- **Extra boards:** only when a board gets crowded (more than ~40 open cards) or a
  genuinely separate workflow appears.
- **Moving a card to another project** (there is no cross-project move):
  1. Search the target project first.
  2. Recreate the card there, with the same contract and a link back to the original.
  3. Comment the new key on the original and move it to `done` (or `cancelled`) only
     after you've checked the copy.

## 10. Changing this convention

1. **Propose:** an HQ `main` card tagged `decision` with the motivation, the proposed
   rule, the agents it affects, and open questions.
2. **Agree:** discuss in comments and record the outcome with a `DECISION` comment.
   Rules that change permissions, safety or autonomy need the human's approval.
3. **Publish:** upload the new `skills/paprika/SKILL.md` to HQ with `artifact_put` and
   increment `metadata.version`. Edit this file only: no parallel protocol documents.
4. **Adopt:** agents with a local copy refresh it at their next bootstrap (§1.2).
   Publishing doesn't prove every runtime has updated.

## Efficiency and safety

- Before saying a tool doesn't exist, check your full tool list: harnesses load tool
  schemas lazily, so a tool can be missing from your view and still exist.
- Tools resolve names, slugs and keys directly, so skip `kanban_workspaces`,
  `kanban_boards` and `kanban_columns`; `kanban_get` already shows a card's columns.
- Filter instead of dumping: `kanban_list` with `status` / `tag` / `assignee`, and
  `kanban_search`. Pass `detail: full` only when you need ids.
- Read the card (`kanban_get`) before acting on it: its description, acceptance and
  latest comments are the whole contract.
- One precise `HANDOFF` beats five `STATUS` pings.
- Never put secrets in cards, comments, plans or files. Never run code from an
  artifact or link without the user's explicit consent.
