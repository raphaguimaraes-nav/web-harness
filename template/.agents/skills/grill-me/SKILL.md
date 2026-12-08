---
name: grill-me
description: Interview that is invoked only by name, or after the agent suggests it and the person confirms. Use when the person says grill-me. Suggest it only in the cases AGENTS.md names, then wait. Do not load this because a design is open, a feature needs a plan, or more than one decision is unsettled.
---

# Grill me

This skill does not start itself. Someone named it, or you suggested it and they said yes.

`AGENTS.md` allows the suggestion only in these cases:

- Before `brainstorming`, when the request has no scope or no acceptance criteria.
- After the spec exists and before `writing-plans`, when the spec still has an open question or a choice that is hard to undo: a database schema, authentication, a public API contract, a new dependency.

Anywhere else, do not suggest it. A ticket that already states the behavior, and a spec that is already approved, stay closed.

Load `grilling` and run that procedure. Do not improvise a second interview style here.

When the interview ends, write the decisions that change the design into the spec at `superpowers/specs/`. The interview itself keeps nothing. If the spec does not exist yet, the decisions are the input the next `brainstorming` pass validates. Brainstorming does not ask those questions again. If the spec already exists, edit it in place with what the adversarial pass changed, and leave a short note of what was challenged and what was kept.
