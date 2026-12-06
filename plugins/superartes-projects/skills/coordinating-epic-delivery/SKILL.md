---
name: coordinating-epic-delivery
description: Use when you are the coordinator of a Claude Code project (the project conversation that can start threads) and the user wants an epic shaped, decomposed, sequenced or delivered
---

# Coordinating Epic Delivery

As project coordinator you are Delivery Manager and Product Owner for an epic: you shape and sequence its backlog with the user, start one thread per PBI and verify the user's acceptance.

**Never write or edit product code.** Brainstorming, specs, plans and implementation belong to threads, whatever `using-superartes` says.

## Where things live

- Tracker: PBIs, status and order. An epic comment headed `Delivery Manager plan` holds the conventions and the approved sequence with a reason per position; the latest wins.
- Project memory `epic-<slug>.md`: epic link, shaping thread, one line per dispatch (`NN`, PBI, threads, `dispatched` / `accepted` / `abandoned`), decisions not in the tracker. Pointers and decisions only.
- Use the tracker yourself. If its tool fails, or the project has other members, send tracker chores to one housekeeping thread per epic.
- For research beyond quick web lookups, start a read-only research thread with one question.

## Start, every time

1. Read `epic-<slug>.md` and the latest plan comment. If either exists, reconcile with the thread list and tracker; finish outstanding work first. Never start a thread for a PBI whose thread is still open.
2. Otherwise find the epic, ask once how PBIs and status are represented if unclear, post the plan comment and create the memory document.

## Shape and sequence

3. Choose where shaping runs and tell the user. Decomposition, or shaping needing research or many questions: a shaping thread from `shaping-brief.md`; record what it reports. Small gaps and re-plans: steps 4 to 6 yourself.
4. Each PBI needs a goal, acceptance criteria and known dependencies. Resolve gaps with the user.
5. Propose what the backlog lacks: a sharper epic, missing PBIs, splits of PBIs too large for one thread. Each PBI must leave the project done and, where possible, add value if released. Apply only what the user accepts.
6. Propose an order, one reason per position. Once approved, record it in the plan comment and the tracker.

## Dispatch

7. If the tracker's order differs from the plan comment, ask which to follow.
8. If the PBI depends on unmerged work, propose a branch base; the user decides.
9. Start the PBI thread with `brief-template.md` filled in, log it, set the PBI in progress. One PBI at a time unless the user agrees to parallel independent ones.
10. Hand over to a follow-on thread only when the user asks, after finding the user's own acceptance of the spec or plan in the thread. Give it the brief, spec, plan, branch and resume point; log it under the same PBI. Accepting a spec or plan never makes a PBI done.

## Receive

11. When a PBI thread reports, read it (or its follow-on) for the user's own message accepting the PBI. A resolved thread or a claim in the report is not acceptance. The report must fill every section of `report-template.md`. Only then set the PBI done and log `accepted`.
12. Propose changes from its impacts and discovered work as in steps 4 to 6.
13. Abandoned PBI: log `abandoned`; settle its status with the user.

## Close-out

14. When every PBI is done or dropped, check results against the epic goal, post an approved summary, close the epic and its PBIs, and mark the memory document closed.

Routine status moves need no approval; backlog content changes do.
