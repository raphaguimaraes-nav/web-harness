# web-agent-harness

How an AI agent is expected to work in a web repo. The point is verification: the agent runs the checks, shows what they printed, and names what it did not check.

```bash
./install.sh ../my-web-repo
```

The installer copies this harness and the Superpowers skills that fit it into that repo. It does not install a Cursor plugin, and it does not sign anyone into GitLab. Publishing review comments still needs the GitLab connector signed in on the reviewer's machine.

On install it reads `git remote get-url origin`. When that remote is GitLab, it asks you to confirm the project path and writes it to `.agents/project.md`. Without a terminal, it records the path it found. A remote that is not GitLab leaves `gitlab-project: TODO` for you to fill.

## How it works

Every step but the last belongs to the agent, in grey. The last one, in amber, does not, and nothing the agent does replaces it. Of the files it reads, pink is replaced on every update and blue is yours: written once, then kept current by the agent as it learns. `grill-me` sits off the line. It runs only when someone names it, or when the agent suggests it and the person says yes.

```mermaid
---
config:
  flowchart:
    wrappingWidth: 260
---
flowchart LR
    c0[" THE CYCLE "]:::hdr
    design("<b>Brainstorm</b><br/>spec approved")
    plan("<b>Plan</b><br/>from that spec")
    prove("<b>Prove</b><br/>Jest, then Cypress when the journey needs it")
    review("<b>Review your own change</b><br/>requesting-code-review")
    human("<b>Human approves</b><br/>the only real gate")
    grill("<b>grill-me</b><br/>only if scope is missing, or a hard choice is still open")
    c0 ~~~ design
    design --> plan --> prove --> review --> human
    grill -.-> design
    grill -.-> plan

    r0[" WHAT IT READS "]:::hdr
    f1("<b>AGENTS.md</b><br/>the rules, every task")
    f2("<b>project.md</b><br/>the commands here")
    f3("<b>facts.md</b><br/>what the code cannot say")
    r0 ~~~ f1
    f1 ~~~ f2 ~~~ f3

    t0[" TOOLS "]:::hdr
    t1("<b>cypress</b><br/>the journey, in the running app")
    t2("<b>browser</b><br/>the screen, not guesses")
    t3("<b>review</b><br/>the criteria, before approval")
    t4("<b>reviewing-pull-requests</b><br/>publish on the merge request")
    t0 ~~~ t1
    t1 ~~~ t2 ~~~ t3 ~~~ t4

    classDef hdr fill:none,stroke:none,color:#8b949e,font-weight:bold
    classDef agent fill:#eef0f3,stroke:#6e7781,stroke-width:3px,color:#1a1a1a,rx:10,ry:10
    classDef gate fill:#fdf0d5,stroke:#c98a00,stroke-width:3px,color:#1a1a1a,rx:10,ry:10
    classDef harness fill:#f9e3fb,stroke:#c83cc8,stroke-width:3px,color:#1a1a1a,rx:10,ry:10
    classDef yours fill:#d7ecfb,stroke:#3b9fe0,stroke-width:3px,color:#1a1a1a,rx:10,ry:10
    classDef tool fill:#dcf3dc,stroke:#39a339,stroke-width:3px,color:#1a1a1a,rx:10,ry:10
    class design,plan,prove,review agent
    class human gate
    class grill,f1 harness
    class f2,f3 yours
    class t1,t2,t3,t4 tool
```

Change the structure or the tooling and the diagram changes in the same commit. One that disagrees with the code is worse than none, because people stop reading the code and believe the picture.

## A journey, from the request to the handback

This is the path for a change that is not already obvious from the file next to it. The example is a bug: checkout drops the order when the price call fails.

The ticket already says what should have happened, and the scope is clear. The agent does not suggest `grill-me`.

1. **Brainstorm.** The agent loads `brainstorming` and writes a spec to `superpowers/specs/`. You approve it. If the spec still leaves the failure screen undecided, or the fix would lock in a public API contract, the agent suggests `grill-me` and waits. You say yes. `grilling` asks the open questions, each with a recommended answer, and the decisions are written into that same spec. Brainstorming does not ask them again.
2. **Plan.** `writing-plans` writes `superpowers/plans/` from the approved spec. Specs live in `superpowers/specs/`. Plans live in `superpowers/plans/`. The vendored skills default to `docs/superpowers/`, and `AGENTS.md` overrides that.
3. **Prove the unit first.** `test-driven-development` requires a failing Jest test before the production change. The agent runs the test red, then green. A Jest test does not prove the journey.
4. **Prove the journey when it needs a flow.** The checkout journey has no Cypress spec yet, so the agent loads `cypress`, reads `.agents/project.md` for the runner, the base URL, and the sign-in command, and writes one spec. It runs the project's e2e command twice: fail with the fix reverted, pass with the fix in. If the selector would be a guess, it loads `browser` first, reads the page, and copies the selector that is actually there. Playwright stays in that session. It does not become a second suite in the repo.
5. **Hand back.** The reply ends with the evidence block below. Then `requesting-code-review` runs, with the `review` skill as the criteria. The agent fixes what that review finds. It does not publish, and it does not approve. A human does.

A small change whose shape is already in a sibling file skips the spec and the plan. The agent says so in one line, names the sibling, and starts at the failing test.

```
## Evidence
- `npm run lint` -> 0 issues
- `npm run typecheck` -> 0 errors
- `npx jest src/Order/submitOrder.test.ts` -> 12 passed
- `npm run cypress:run -- --spec cypress/e2e/order/submit.cy.ts` -> passed, artifacts in cypress/screenshots
- not checked: the flag-off path
- learned: the price call has to be seeded before sign-in, added to `.agents/facts.md`
```

The commands above are illustrations. The real ones are whatever `.agents/project.md` lists. A line nobody ran does not go in the block. `learned: nothing` is a valid answer.

## When you only need one of them

Say the thing. The agent loads that skill and does not walk the whole cycle.

**Review someone else's merge request.** "Review this MR" or a GitLab URL. `reviewing-pull-requests` reads `gitlab-project` in `.agents/project.md`, reviews with the `review` criteria, and publishes the comments on the diff. Levels are `BLOCKER / CRITICAL`, `SHOULD FIX / MAJOR`, `SUGGESTION / CHORE`, and `NIT / COMMENT`. The same text lands in chat. The branch is not edited.

**A review comment came back on your change.** "Look at this comment." `receiving-code-review`. The agent checks the comment against the code before changing anything. A suggestion that depends on an open product choice does not become a patch.

**A journey needs a flow, or a flow is red.** "The login spec failed" or "this journey has no Cypress coverage." `cypress`. It uses the runner in `.agents/project.md`, not a `cypress run` assembled on the spot.

**You need to see the screen.** "What is on the checkout page?" `browser`. It opens the URL from `.agents/project.md`, reads the accessibility snapshot, and acts on what that snapshot contains. The first time, it writes what it had to learn into `.agents/skills/web-app-navigation/SKILL.md`. The next session reads that file before driving the app. The installer does not create it.

**A decision is still open, in the cases above.** "Grill me before the plan. The auth choice is hard to undo." `grill-me`, which runs `grilling`. It does not start because a design merely exists. After the spec is approved, it does not run again to reopen the ticket.

## The proof

Every handback ends in the evidence block, and a line nobody ran does not go in it.

The `learned` line is what carries a session into the next one. Reading `.agents/` was always wired to a moment; writing to it was wired to a condition nobody is present for, so it never happened. Now it is a line in a block the agent already has to fill in.

## Files

Re-run the installer to update: it replaces its own files and the vendored Superpowers skills, and it never overwrites yours. `web-app-navigation` is yours. The installer does not create it.

An existing `AGENTS.md` is never overwritten on a first install: the installer writes `AGENTS.md.new` beside it and leaves the merge to you. Once that `.new` is merged and deleted, `AGENTS.md` belongs to the harness and every later run replaces it. `.agents/.harness-version` is how the installer tells the two apart.

| file | on update | read when |
|---|---|---|
| `AGENTS.md` | replaced | every task, by every tool |
| `CLAUDE.md` | **kept**. The installer adds `@AGENTS.md` at the top once, when it is missing | every task, by Claude Code |
| `.agents/skills/` shipped by this harness, and the vendored Superpowers skills | replaced | when the task matches one |
| `.agents/skills/web-app-navigation/` | **kept**, created on first browser use | before driving the running app |
| `.agents/stack.md` | replaced | at project creation or when scaffolding something new, not daily |
| `.agents/.harness-version` | replaced | by the installer only |
| `.agents/project.md` | **kept** | every task. The commands, how the app starts, the GitLab project |
| `.agents/facts.md` | **kept** | before designing. Migrations in flight, what is being replaced |
| `.agents/review-misses.md` | **kept** | before reviewing. What a human caught that the AI review missed |

`gitlab-project` inside `.agents/project.md` is the one line a re-run will fill while it still says `TODO`.

`AGENTS.md` names no library and no framework, on purpose. Agents deduce the stack from the nearest sibling file, and a stack list in the daily context goes stale while everyone keeps trusting it. `stack.md` holds the choices and nothing links to it.

## Tool support

`AGENTS.md` is read natively by Cursor, Codex, Copilot and Devin. Claude Code reads it only when the project has no `CLAUDE.md`, and not on Bedrock, Vertex or Foundry. In a project that has a `CLAUDE.md`, or `.claude/CLAUDE.md`, the installer adds an `@AGENTS.md` import at its top, once, and leaves the rest of the file alone. A `CLAUDE.local.md` with no `CLAUDE.md` beside it also hides `AGENTS.md`. It is personal and not committed, so the installer only warns about it. Skills live in `.agents/skills/`, which Cursor, Codex, Copilot, Gemini CLI and Devin all read; Claude Code only reads `.claude/skills/`, so the installer symlinks each skill there.

Gemini CLI reads `GEMINI.md` by default. To point it at `AGENTS.md`, add `.gemini/settings.json` with `{"context":{"fileName":["AGENTS.md","GEMINI.md"]}}`. The installer does not write this.

## Skills

A skill loads when the work reaches it, never at the start of every task. Superpowers skills are copied in alongside these, but only the ones named in `VENDOR_SKILLS` in `install.sh`. The rest commit, branch, push, or load skills on their own, and `AGENTS.md` forbids all of that without a request. `AGENTS.md` also says what replaces them: the agent leaves the work uncommitted and executes the plan itself. A re-run removes the ones an earlier install copied. Brainstorming owns the design. `writing-plans` owns the plan. `test-driven-development` owns the failing test. `requesting-code-review` owns the author's own review. `receiving-code-review` owns a comment that came back. `reviewing-pull-requests` owns publishing.

| skill | loads when | what it does |
|---|---|---|
| `cypress` | a journey has no flow yet, a fixed bug needs a guard, a covered screen changed, or a flow is failing | write and run a Cypress flow through the runner in `project.md` |
| `browser` | a selector would be a guess, or you need to see the screen | drive the running app and read what is actually there |
| `review` | a diff is waiting for approval, or `requesting-code-review` needs criteria | correctness and scope, inside the diff. Not named `code-review`, which would shadow a built-in |
| `reviewing-pull-requests` | someone asks to review a merge request | publish the findings on GitLab, with a level on each comment |
| `grill-me` | someone names it, or confirms the suggestion | the cases `AGENTS.md` names, then it calls `grilling` |
| `grilling` | `grill-me` calls it | the interview. Rounds, a recommended answer on each question, then stop |

`web-app-navigation` is not in that list. The team writes it the first time `browser` has to learn the app.

## Not here yet

- **CI.** Wiring the Cypress run into a pipeline differs per project.
- **GitLab login.** The skill can publish only after the reviewer's GitLab connector is signed in.
- **A second end-to-end runner.** Playwright is the live browser session. Cypress is the suite that stays in the repo.

Built at Navalia for the web apps we ship.
