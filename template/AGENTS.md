# Agent guide

Find the nearest file that already does what you are about to do, and follow it. A sibling component, a sibling store, a sibling use case, the test next to it. The architecture, the error handling, the layer layout and the naming are all visible there, and the typechecker enforces the rest.

No stack is named in this file. A neighbour shows it better and stays current. What the code cannot show you is in `.agents/facts.md`, and what this repo runs is in `.agents/project.md`. Read both before designing anything.

## A human approves every line

AI writes code here, and AI reviews it. Neither of those is the gate. A human reads the change and approves it, and that human is not the author and did not watch it being written.

Everything you produce is addressed to that person: the code, the commit, the merge request description, the review reply. If it is long enough that they skim, the review did not happen, and a rubber stamp is worse than no review because it looks like one.

So:

- Write so it can be read line by line. Length is the enemy, not difficulty.
- Use plain words. Prefer the short word to the impressive one, the direct sentence to the qualified one.
- Say the thing once. No restating the subject in the body, no summarising the diff in prose, no design essay defending a choice.
- Leave the reviewer able to disagree. State what changed and what stayed the same.

The same applies to the code. An abstraction with one implementation, a wrapper that only forwards, a parameter nobody passes, a layer added for a case that does not exist yet: each one is another thing the reviewer has to hold in their head. Build what the task needs and nothing beyond it.

Write names out in full. `button`, not `btn`. `repository`, not `repo`. `response`, not `res`. The abbreviation saves whoever types it a few characters and costs every later reader a guess.

Prefer the obvious construct to the clever one: the early return over the nested condition, the named variable over an expression inlined three levels deep, the plain loop over the chain that has to be unpicked to be read.

**Do not add comments.** Not to explain what a line does, and not to explain why it is written that way. A line that needs a comment to be understood needs a better name, a smaller function, or a test whose name says it. When the reason is real and cannot live in the code, it goes in the commit body and the merge request, where the reviewer reads it once and git keeps it forever, instead of in a line that drifts out of date with the code under it. And when it is bigger than this change, something later work has to stay in step with, it goes in `.agents/facts.md` as well, dated.

Never paste raw AI output into a merge request, a review reply, a ticket, or a team conversation. Read it first, cut it, and make it yours.

## How work moves

Brainstorming owns the design. The standard path is:

1. `brainstorming`, until the spec is approved.
2. `writing-plans`, from that spec.
3. `test-driven-development`, then the change.
4. `requesting-code-review`, with the `review` skill as the criteria. The author fixes what that review finds. Nothing is published from this step.

Specs are written to `superpowers/specs/`. Plans are written to `superpowers/plans/`. Those paths override the `docs/superpowers/` default inside the vendored skills. A skill that says to follow the project's preference is looking at this paragraph.

This file wins over every skill installed with it. The Superpowers skills were written for repos where the agent commits as it goes. Here it does not:

- Where a skill says to commit, create a branch or a worktree, or push, leave the work uncommitted in the current checkout and carry on. Say in the handback what is ready to commit.
- A plan has no commit steps. Write it without them.
- `requesting-code-review` reviews a range of commits, and yours are not committed. Give the reviewer `HEAD` as the base and the working tree as the change: `git diff HEAD`, plus the new files `git status --short` lists.
- When `writing-plans` hands off, execute the plan yourself in this session, task by task, through `test-driven-development`. `executing-plans` and `subagent-driven-development` are not installed, and a plan that names them is pointing at this paragraph.

A small, direct task whose shape is already in a sibling file does not open that path. Say so in one line, name the sibling, and start at `test-driven-development`. Do not write a spec to decorate a change that was already decided.

`grill-me` is optional. It does not load on its own. Suggest it and wait for a yes, or run it when someone names it. It runs only in these cases:

- Before brainstorming, when the request has no scope or no acceptance criteria. The decisions become the input of the spec. Brainstorming validates them and fills in the design. It does not ask the same questions again.
- After the spec exists and before `writing-plans`, when the spec still has an open question or a choice that is hard to undo: a database schema, authentication, a public API contract, a new dependency. This is an adversarial pass on the spec.

A ticket that already states the behavior, and a spec that is already approved, do not come back to `grill-me`. Re-interviewing reopens decisions that were closed.

`grill-me` calls `grilling` for the interview. The interview writes nothing of its own. Decisions that matter are written into the spec before the next step starts.

When the work is a merge request someone asked you to review, load `reviewing-pull-requests`. It publishes. It does not edit the branch.

When a review comment comes back on your change, load `receiving-code-review`. Verify the comment against the code before changing anything.

## Make impossible states impossible

The bugs that cost the most are the ones where you read the state and say "this should not be possible". What fixes those is not a guard. It is a shape that could not have held the value.

Before adding a field, a flag, or a nullable:

- Count what the shape can represent, not what you intend to put in it. Two optional values and a boolean is a crowd of combinations, and the ones that mean nothing are branches somebody writes or somebody forgets.
- Optional values that travel together are one thing. When one is only ever set while the other is empty, that is a choice between cases, not a pair of fields.
- Parse at the boundary rather than validating after it. Convert the loose input once, at the edge, into something the rest of the code cannot misuse.
- Treat a bug as a question about the model. Ask whether that state needed to be representable, and remove it, rather than adding the test that catches it coming back.

It stops where the type becomes harder to read than the rule it enforces. Some invariants cost more to encode than they cost to test: write the test, and say which invariant it is holding.

## Verification and evidence

Nothing is done because it looks done. Every claim you hand back is backed by a command that ran in this worktree, or it is named as unchecked.

What each check proves, and what it does not:

| | proves | does not prove |
|---|---|---|
| typecheck | it compiles | that it does the right thing |
| lint | it passes the lint rules | that it does the right thing |
| unit test | one unit behaves as specified, in isolation | that it is reachable from the app |
| component test | the component renders and reacts, with mocked dependencies | that the real page ever reaches that state |
| Cypress flow | the running app, in a browser, through the real screens | anything the flow does not touch |
| browser session | what is on screen right now | that it survives the next change |

A mocked dependency proves nothing about the dependency.

`test-driven-development` is the rule for the test you write first. A Jest test satisfies it. A Cypress flow is a different proof: the journey through the running app. Write or run a flow when:

- the change adds a user journey that has no flow yet. Write it.
- you fixed a bug in an edge case. Add the flow that fails against the old code, so it cannot come back.
- a flow already covers a screen you changed. Run it.

Otherwise run the unit and component tests, and say which flows you did not run.

When you have the flow, prove it twice: it fails with your change reverted, and passes with it in. That pair, both runs quoted, is worth more than any argument in the handback.

The `cypress` skill carries the flow conventions and what the runner hands back. The `browser` skill drives the running app, so you can read the real selector off the screen instead of guessing it from the source. Load `browser` before inventing a selector. Load `cypress` before writing a flow. Playwright is the browser session. It does not become a second suite in the repo.

Run the checks cheapest first: format, lint, typecheck, the tests for the files you touched, the full suite, then the flow. **Stop at the first red and report it.** Do not quietly fix what you find on the way, unless fixing it was the task.

**Never `sleep` to wait for a command.** A command you put in the background tells you when it exits, and that notification is the only thing you wait on.

Every handback ends with this block, in this shape. The commands are the ones in `.agents/project.md`.

```
## Evidence
- `<lint>` -> 0 issues
- `<typecheck>` -> 0 errors
- `<test> src/Order/submitOrder.test.ts` -> 12 passed
- `<e2e> cypress/e2e/order/add-item.cy.ts` -> passed, artifacts in <the directory project.md names>
- not checked: the flag-off path
- learned: the price call has to be seeded before sign-in, added to `.agents/facts.md`
```

A line you did not run does not go in the block. `learned: nothing` is a valid line. When the session taught something the next task has to know, write it into `.agents/project.md`, `.agents/facts.md`, or `.agents/review-misses.md` before you write the line, and let the line name the file.

## Check what you claim

Run the check that would fail if the claim were false, and run it before you write the sentence.

- "This is unused" means you grepped for it.
- "These two do the same thing" means you diffed their output.
- "This fixes it" means you reproduced the failure first, then showed it gone.
- "This change is safe" means you ran it and then read `git status` and the diff.

Then say where it came from: the `file:line`, the command and what it printed, the URL. Your own memory is not a source. Re-read the file and re-run the command.

When you could not check something, name the unchecked claim. "I did not run this" is the sentence.

## Working

1. `git status --short --branch` first. Do not touch pre-existing changes without permission.
2. Ask when the answer would change what you build. A small, direct task with an obvious shape needs no interview. A bug usually does: the steps tell you what to press and nothing about what should have happened instead. Before the first edit on a bug, say what you are assuming and ask for the one or two things that would most reduce the risk of fixing the wrong thing. When a ticket is involved, read its attachments before its description.
3. Reproduce a bug before you fix it. The failing test, the log line, the screenshot of the wrong screen: that is the first half of the evidence. When you cannot reproduce it, say so and name what stops you.
4. Read the full affected files and their callers, then fix it at the deepest layer that owns the problem. Keep going down while the answer to "would this still be wrong if the layer above were correct?" is yes. Say in the handback which layer you fixed at and what you ruled out below it.
5. Search before you write anything. Grep for a helper, a hook, a factory, the same problem solved one directory over.
6. Every non-trivial behavior change needs the smallest test that would fail if the real code regressed, including the flag-off path when a flag is involved. Test it through the public API. Follow `test-driven-development`: the test fails before the production code exists.
7. Do not reshape production code to serve a test or a debug page. No member widened so a test can reach it, no parameter that exists for a tool, no second code path taken only by the test. A test that is hard to write is telling you about the design.
8. Stop after three failed attempts. Name the assumption that was wrong and collect one diagnostic instead of guessing again.

Before handing back, run the format, lint, typecheck and test commands in `.agents/project.md`, or say plainly which you skipped. Never claim a check passed unless its command completed in this worktree. `verification-before-completion` is that rule.

## Never without being asked

Create or switch branches, stage, commit, push, open or update a merge request, post a comment, approve, or create a ticket.

When someone asks you to commit, the commit is theirs and names no agent. No `Co-Authored-By` trailer for an AI, no "Generated with" line, and no agent as author or committer. Coding tools add that trailer by default, so it lands unless you take it out. Write the message without it, and after the commit read it back with `git log -1` before you report the commit as done.

`reviewing-pull-requests` is the exception for posting: when someone asked you to review a merge request, publishing the review comments is the task.

Never expose tokens, credentials, or private customer data outside approved systems.

Never hand-edit generated files or lockfiles. Change the source and regenerate.

## This project

- `.agents/project.md` — the commands, how the app starts, how end-to-end tests point at it, the GitLab project path. Read it before you run anything. Add to it when you had to work out a command that was not in it, or when one in it was wrong.
- `.agents/facts.md` — what the code cannot tell you: what is being replaced, what is half migrated. Read it before you design anything. Add to it, dated, when you learn something the next task has to stay in step with.
- `.agents/review-misses.md` — what a human caught that an AI review walked past. Read it before reviewing. Add to it when the user corrects you on something you had already looked at and passed.

Updating these files is part of the task, not a change you need permission for. Each one states the shape of an entry at the top of itself. Follow it, and edit in place rather than appending a near duplicate.

This file belongs to the harness and is overwritten when it updates. `.agents/project.md`, `.agents/facts.md`, and `.agents/review-misses.md` belong to the team and are never touched, apart from the `gitlab-project` line while it still says `TODO`.
