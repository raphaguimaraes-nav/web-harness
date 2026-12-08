---
name: browser
description: Drive the running web app in a browser to see what is actually on screen. Use to confirm a change by hand, find the real selector of a control, reproduce a bug, or check a screen before writing a Cypress flow for it.
---

# Browser

Cypress proves a journey. This proves what is on screen right now, which is what you need while building and before writing the flow that will drive it.

Playwright, or the browser tools already available in this session, is how you drive it. This does not add a Playwright suite to the repo. The flow that stays, and runs again tomorrow, is Cypress.

Launch the app with the command in `.agents/project.md`. Open the URL that file names. Everything after that is the browser in this session.

## The loop

1. Read the accessibility snapshot of the current page.
2. Act on a selector that snapshot contained: click, type, select.
3. Wait until the snapshot changes, or until the selector you expected appears.

Never act on a page you have not read. Coordinates from a screenshot and selectors remembered from the source are both guesses, and both fail quietly.

Never `sleep`. Wait on the page.

## Spend as few turns as you can

- Once you know the steps, run them together and read the page at the end.
- Let the action return the next snapshot. Do not follow every click with a separate full-page read.
- Ask for the element you need when you do not need the whole page.

## Use it to find real selectors

This is the highest value use. Before writing a Cypress flow or asserting on a selector, read the page and copy the selector that is actually there. One inferred from the source is a guess.

Changing copy changes accessible names. Changing the tree changes what is addressable. The page is the source of truth, not the code you just read. The convention in `.agents/project.md` still decides whether the flow stores a role and name or a test id.

## Write down what you learn

The browser tools know how to drive a browser. They do not know this app: which screen sign-in lives on, what the header links are called, that one list needs a place picked before it renders. Working that out from scratch costs a session every time.

So keep it. `.agents/skills/web-app-navigation/SKILL.md` is this project's map, written by whoever learns something and read before the next session touches the browser. Create it on first use:

```markdown
---
name: web-app-navigation
description: Drive this app in the browser: launch, sign in, reach each area, and the gotchas that cost a session. Use with the browser skill whenever interacting with the running app.
---
```

Claude Code only finds skills under `.claude/skills/`, and the installer links only the skills that existed when it ran. Link this one when you create it:

```bash
ln -s ../../.agents/skills/web-app-navigation .claude/skills/web-app-navigation
```

What goes in, each entry short enough to scan:

- **Recipes.** The exact steps for the paths you take often: reach the home screen, sign in, reach each main area.
- **Selectors.** The ones that matter, grouped by screen. These rot, so note how to re-derive them: read the page.
- **Gotchas, with the cost.** What looked broken and was not. A screen that needs a precondition, a list that renders empty until something is selected, a consent dialog that only appears on first launch.

Add an entry when something cost you more than a minute and the code could not have told you. Keep it a map, not a manual. Fix entries that turn out wrong rather than appending a correction underneath.

The installer does not create this file and does not overwrite it.

## What it cannot prove

It shows the state you reached by hand, right now. It does not prove the app reaches that state on its own, or that it still will after your next change. When something matters enough to confirm this way, it matters enough for a Cypress flow. The real check goes in the evidence block.

Read a screenshot before concluding anything about a failure. The common case is that navigation worked and the assertion target moved.
