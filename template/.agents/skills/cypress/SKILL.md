---
name: cypress
description: Write and run Cypress end-to-end flows against the running app. Use when adding a flow for a new user journey, guarding a fixed bug with a flow, running the end-to-end suite, or debugging a failing flow.
---

# Cypress flows

A flow is the check that proves the running app, in a browser, through the real screens. It is also the slowest, so it earns its place: a new journey, or an edge case that was broken once.

A Jest test is not this check. `test-driven-development` already required the failing unit or component test. Load this skill when the journey itself needs a flow.

## 1. Discover, before writing anything

Never write a flow from this file alone. The things that decide whether it runs are per repo:

- Read `.agents/project.md`: the runner command, the base URL, how sign-in works, the selector convention, where artifacts land.
- Read `.agents/skills/web-app-navigation/SKILL.md` if it exists. The recipes and selectors somebody already learned in the browser are the same ones the flow needs.
- Read one existing flow end to end, and every command file it imports. The entry that opens the app and signs in already exists. Reuse it. Do not re-derive it.
- Read how this repo points the app at a backend. Some repos hit a shared environment. Some hit a local mock. `.agents/project.md` says which. Do not add a mock the repo does not have.

If a control you need to use has no accessible name and no test id, add the selector the project convention asks for before writing the flow. A flow that matches loose visible text breaks on the next copy change.

## 2. Write

- One journey per file. A file that covers two is a file nobody can read a failure from.
- Reuse commands that already exist under the Cypress support directory.
- Prefer waiting on a state over waiting on a duration. A fixed wait is either flaky or slow, and usually both.
- Assert with the selector convention in `.agents/project.md`.

## 3. Run and hand back

Run through the runner in `.agents/project.md`, never a bare `cypress run` you assembled yourself. The runner is what this repo actually configures.

Prove a new or changed flow twice when it guards a bug: it fails with the fix reverted, and passes with the fix in. Quote both.

What comes back as evidence, best first:

- the runner's pass or fail for that spec, not a log you interpreted
- the artifact directory `.agents/project.md` names, for the failure screenshots

Put the flow path and the artifact directory in the evidence block.

## When a flow fails

Read the failure screenshot before concluding there is a regression. The common case is that navigation worked and the assertion target moved: a selector was renamed, or the assertion matched copy that changed. Confirm against the running app with the `browser` skill, then fix the flow or the component, whichever is actually wrong.

If the run never reached the app, check the base URL and the sign-in step in `.agents/project.md` before anything else. A flow that opens the wrong host looks exactly like a broken screen.
