# This repo

Fill this in once. The harness never overwrites it, except the `gitlab-project` line while it still says `TODO`.

## Commands

Every capability below needs a command here, or the agent will invent one.

| capability | command |
|---|---|
| format | `TODO` |
| lint | `TODO` |
| typecheck | `TODO` |
| test | `TODO` |
| test one file | `TODO` |
| e2e | `TODO` |
| dev | `TODO` |

A check command must not rewrite files. If the repo has a formatter that writes, the check command is the dry-run form.

Add a row when the repo has a check the table does not list, such as translations or Storybook. Do not invent a row for a tool this repo does not run.

Never run a bare formatter, a hand-built test command, or a one-off dev server. If a command above wraps flags that matter, that wrapper is the command.

## Running the app

How to install, which env file, which host entry, which certificates, and the local URL. One block, copy-pasteable. No secrets.

```bash
TODO
```

## E2E

- Runner: `TODO` (the command in the table above)
- Base URL: `TODO` (the env var or the file that sets it)
- How sign-in works: `TODO` (the existing command or fixture, never a password)
- Selector convention: `TODO` (what a flow matches: role and name, a test id, or both)
- Artifacts land in: `TODO`

## Forge

The GitLab project this repo publishes merge request reviews to. The installer fills it from `origin` when that remote is GitLab.

gitlab-project: TODO

## Anything the agent gets wrong twice

Short entries. If you wrote the same correction in two reviews, it belongs here.
