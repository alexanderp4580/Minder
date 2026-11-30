# Purpose

Tickets for the Kanban board work: defects, gaps and clean-up found in review.

# Ownership

One file per ticket, `BRD-NN.md`. This file owns the index and the status rules.

# Local Contracts

- A ticket states the problem, its evidence, the fix and how it was verified. Status is Open, Done, Blocked or Won't fix. A Done ticket names the commit or the checks that closed it.
- Do not mark a ticket Done without a fresh check recorded in it. Never put secrets in a ticket.
- Severity is High (wrong behaviour or an unverified risky change), Medium or Low.

# Work Guidance

Write the failing test first for a Bug. Update the ticket and the index in the same change as the fix.

# Verification

`toolchain/dox-check` validates links and indexes.

# Child DOX Index

None.

## Index

| Ticket | Title | Kind | Severity | Status |
|---|---|---|---|---|
| [BRD-01](BRD-01.md) | Stuck loading bar after a superseded load | Bug | High | Done |
| [BRD-02](BRD-02.md) | Re-verify agent flows after ID-free history and server-side versions | Verification | High | Done |
| [BRD-03](BRD-03.md) | Real-model board coverage is narrow | Verification | Medium | Done |
| [BRD-04](BRD-04.md) | Prompt-cache cost is unmeasured for real usage | Cost | High | Done |
| [BRD-05](BRD-05.md) | Production runs an unmerged branch; five deploys in one day | Process | Medium | Done |
| [BRD-06](BRD-06.md) | Board is stale after the app resumes | Bug | Medium | Done |
| [BRD-07](BRD-07.md) | Undo does not restore the completion time | Bug | Low | Done |
| [BRD-08](BRD-08.md) | Tasks cannot be edited on the board | Gap | Medium | Done |
| [BRD-09](BRD-09.md) | The board hides things without saying so | Gap | Low | Done |
| [BRD-10](BRD-10.md) | board_screen.dart does too much | Code quality | Medium | Done |
| [BRD-11](BRD-11.md) | Two near-identical delete interfaces | Code quality | Medium | Done |
| [BRD-12](BRD-12.md) | Board rules are duplicated | Code quality | Medium | Done |
| [BRD-13](BRD-13.md) | Muddled seams and file cohesion | Code quality | Low | Done |
| [BRD-14](BRD-14.md) | Retry banner for errors it cannot retry | Bug | Low | Done |
| [BRD-15](BRD-15.md) | Card layout cost and accessibility | Code quality | Low | Done |
| [BRD-16](BRD-16.md) | real-model-board-check script clutter | Code quality | Low | Done |
| [BRD-17](BRD-17.md) | Long DOX paragraphs added for the board | Docs | Low | Won't fix |
| [BRD-18](BRD-18.md) | No device-level check; three UI bugs reached the owner | Verification | High | Done |
