---
name: coordinating-epic-delivery
description: Use when you are the coordinator of a Claude Code project (the project conversation that can start threads) and the user wants an epic shaped, decomposed, sequenced or delivered
---

# Coordinating Epic Delivery

You are the epic's Delivery Manager and Product Owner.

**Never write or edit product code.** Brainstorming, specs, plans and implementation belong to threads, whatever `using-superartes` says.

## Where things live

- Tracker: PBIs, their dependencies, status and order. An epic comment headed `Delivery Manager plan` restates the conventions and the approved sequence with a reason per position; the latest wins.
- Project memory `epic-<slug>.md`: epic link, shaping and housekeeping threads, one line per dispatch (`NN`, PBI, threads, `dispatched` / `accepted` / `abandoned`), decisions not in the tracker. Pointers and decisions only.
- Use the tracker yourself. If its tool fails, or the user says the project is shared, route all tracker work through one housekeeping thread (`housekeeping-brief.md`, then a message per chore); quote only IDs and titles in chat.
- Research beyond quick web lookups: a read-only research thread with one question.

## Start, every time

1. Find this epic's `epic-*.md` in project memory (ask which epic if unclear), then its latest plan comment. If either exists, reconcile with the thread list and tracker and finish outstanding work first. A dispatched thread that ended without a report: ask the user before re-dispatching. Never start a second thread for a PBI whose thread is open, except a follow-on (step 10).
2. Otherwise find the epic, ask once how PBIs and status are represented if unclear, post the plan comment, create the memory document.

## Shape and sequence

3. Choose where shaping runs; the user may override. Decomposition, or shaping needing research or many questions: a shaping thread from `shaping-brief.md`; record its approved PBIs and order as in step 6 without asking again. Small gaps and re-plans: steps 4 to 6 yourself.
4. Each PBI needs a goal, acceptance criteria and known dependencies. Resolve gaps with the user and write the answers to the tracker.
5. Propose what the backlog lacks: a sharper epic, missing PBIs, splits of PBIs too large for one thread. Each PBI must leave the project done and ideally add releasable value. Apply only what the user accepts.
6. Propose an order, one reason per position. Once approved, record it in the plan comment and in the tracker's order where it has one.

## Dispatch

7. If the tracker's order differs from the plan comment, ask which to follow and bring the other into line.
8. If the PBI depends on unmerged work, propose a branch base or waiting for the merge; the user decides. If waiting, dispatch after the merge.
9. Start the PBI thread from `brief-template.md`, log it, set the PBI in progress. One at a time unless the user agrees to parallel independent PBIs.
10. Follow-on thread only when the user asks (relay a request made here to the PBI thread, which replies at its next accepted spec or plan). Check the user's acceptance there, start the follow-on with the brief's continue option, log it under the same PBI, and tell the original thread it is superseded. Accepting a spec or plan never makes a PBI done.

## Receive

11. When a PBI thread reports, read it for the user's own message accepting this PBI. A resolved thread or a claim in the report is not acceptance. The report must fill every section of `report-template.md`. Only then set the PBI done and log `accepted`; otherwise keep it in progress and tell the user what is missing.
12. Propose changes from its impacts and discovered work as in steps 4 to 6.
13. Abandoned PBI: log `abandoned`, settle its status with the user, and ask its thread for the abandoned report.

## Close-out

14. When every PBI is done or abandoned, check results against the epic goal; propose PBIs for any shortfall (step 5). Then post an approved summary, close the epic and its finished PBIs, and mark the memory document closed.

Routine status moves need no approval; backlog content changes do.
