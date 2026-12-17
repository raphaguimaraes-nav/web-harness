# Working on this repo

This is the harness itself, not a project using it. What ships to other repos lives under `template/`. `vendor/superpowers/` is a copy of the Superpowers skills, license included, and `install.sh` is what copies both into a project. `README.md` is how a person learns to use the result.

The `template/AGENTS.md` in here is the file every installed project reads on every task. It is the most expensive file in the repo to get wrong, and the cheapest to make too long. Add a rule only when you have watched an agent get it wrong without it, and say what the failure was.

Do not edit files under `vendor/superpowers/`. Replace that tree when you mean to take a newer Superpowers, and keep its `LICENSE` beside it.

Only the skills in `VENDOR_SKILLS` in `install.sh` reach a project. When you replace the tree, grep the new skills for commit, branch, worktree, push, and the names of skills that are not installed. A new skill, or a new step in a kept one, that does any of that either stays out of the list or gets a line in the precedence paragraph of `template/AGENTS.md`. A skill taken out of the list goes into `RETIRED_SKILLS`, so a re-run removes it from projects.

## Commits name no agent

A commit in this repo names no agent: no `Co-Authored-By` trailer for an AI, no "Generated with" line, and no agent as author or committer. The person who asked for the commit is its author. Coding tools add the trailer by default, so take it out before committing and read the message back with `git log -1`. `template/AGENTS.md` ships the same rule to projects. Change one, change the other.

## The diagrams are part of the structure

`README.md` carries one Mermaid diagram in three bands: the cycle, the files the agent reads coloured by who owns them after an install, and the skills. It is the first thing a reader sees and the only picture of the repo that exists.

**Change the structure or the tooling, change the diagram in the same commit.** A skill added, renamed or removed; a file that moves between harness-owned and team-owned; a step added to the cycle. A diagram that disagrees with the code is worse than no diagram, because people stop reading the code and believe the picture.

It is Mermaid rather than an exported image on purpose: a diff shows the change, nobody needs a drawing tool to fix a word, and the agents that read this repo can read it too. Keep it that way.

## No counts in prose

Never write a number of skills, commands, or rules. The number is right on the day it is written and wrong the first time anyone adds one, and nothing fails when it goes stale: the reader simply believes it. Name the thing, not how many there are, and let the list, the table or the directory be the count.

## Before handing back

Run the installer's scenarios and the linter, rather than reasoning about the script:

```bash
tests/install.test.sh && shellcheck install.sh tests/install.test.sh
```

The script's `echo` is not evidence that a file was written, so each scenario reads the files the installer left behind. A change to what `install.sh` does comes with a scenario that fails without it. Break the script on purpose once and watch that scenario fail before you trust it. CI runs both on Linux and on macOS, including the old bash macOS ships.

Every Mermaid block has to render. The extractor below is the check, and a broken diagram fails it:

```bash
npx -y @mermaid-js/mermaid-cli@latest -i diagram.mmd -o /tmp/out.png
```

Nothing in this repo may name a client, a person, an internal host, a ticket key, or an account. It is public. The Superpowers copyright in `vendor/superpowers/LICENSE` stays.
