---
name: reviewing-pull-requests
description: Use when the user asks to review a merge request, pull request, MR, or the current branch before merge. Also use when they paste a GitLab merge request URL or say "revisa esse MR", "review this PR", or "code review". Publishes comments. Does not edit the branch.
---

# Reviewing pull requests

Review the merge request with `requesting-code-review`, using the `review` skill as the criteria, then publish each finding on the affected line. The same text goes on the GitLab diff and in chat. This skill comments. It does not edit the branch, commit, push, or approve the merge request.

`requesting-code-review` says to fix Critical and Important issues. Skip that step here. The author of the merge request fixes them. A wrong finding is not published; say why in chat.

## Classification

Use these labels verbatim. Judge by the meaning, not by the reviewer's wording.

| Level | Meaning | Examples |
|---|---|---|
| **BLOCKER / CRITICAL** | Must be fixed before merge | bug in the main flow, data loss, security or permission hole, broken contract, failing tests |
| **SHOULD FIX / MAJOR** | Fix in this MR unless the author and reviewer agree otherwise | wrong behavior in an edge case a user will hit, missing test for an important path, a design choice that will cost later |
| **SUGGESTION / CHORE** | Worth doing, can be a follow-up | refactor, extra tests for rare edges, docs, small performance gain |
| **NIT / COMMENT** | No action required | naming, style, a question, an observation |

If the reviewer returns Critical, Important, or Minor, remap before publishing:

- Critical → **BLOCKER / CRITICAL**
- Important → **SHOULD FIX / MAJOR**
- Minor → judge again. A follow-up is **SUGGESTION / CHORE**. Naming, style, a question, or an observation is **NIT / COMMENT**.

Write every comment in English: the problem, the proposal, the summary, and the verdict. Do this even when the user writes in another language. Keep the level label exactly as in the table.

## 1. Resolve the project and the merge request

Read `gitlab-project` in `.agents/project.md`. That line is the GitLab project path (`group/subgroup/project`). If it is missing or `TODO`, stop and ask for it. Do not guess a project, and do not review a different one.

Inspect the GitLab connector tools before calling them. If that namespace needs authentication, ask the person to sign in. The installer does not authenticate it. Do not hardcode a host, a group, or a project.

- A merge request URL → pass that URL.
- An iid the user names → `project_id` from `gitlab-project`, plus the iid.
- Otherwise → list opened merge requests for `gitlab-project` whose source branch is `git rev-parse --abbrev-ref HEAD`.

If several open merge requests match, ask which one. If none match, stop and ask for the URL or iid. Do not review a different merge request and do not post comments.

Read the merge request with diffs included. `BASE_SHA` is the diff base. `HEAD_SHA` is the merge request head.

## 2. Request the review

Follow `requesting-code-review`: dispatch a reviewer subagent with the template in that skill's `code-reviewer.md`. The reviewer is read-only on this checkout. Pass the `review` skill and `.agents/review-misses.md` as the criteria.

Fill the template with:

- what the merge request changes
- the requirements, plus this repo's `AGENTS.md` and `.agents/review-misses.md`
- `BASE_SHA` and `HEAD_SHA` from the merge request diff refs

Replace the template's Critical / Important / Minor output with one entry per finding:

- `file`
- `start_line` and `end_line`
- `side`: `new` or `old` (old is a deletion)
- `level`: one of the labels in the table above
- `problem`: what is wrong and why it matters, in one or two sentences, in English
- `proposal`: replacement code, or empty when there is no concrete patch

Keep the template's Strengths and the ready-to-merge assessment. The parent decides the verdict from the levels below.

## 3. Write the comment

Anchor a block on its last new line. For a deletion, use the old line and omit the new line. The first sentence names the range, such as `src/foo.ts:12-18`, or a single line when start and end match.

The body is the text for both GitLab and chat. No line in the body may start with `/`.

Publish a proposal only when it is a concrete replacement. When the fix depends on a product or design choice, say what is undecided and leave the proposal empty. Do not invent a patch.

Use a suggestion fence, and pass that same code as the suggestion, only when the code replaces the single anchored line:

````
**SHOULD FIX / MAJOR**

`src/Order/submitOrder.ts:40` treats 409 as success and continues to confirmation. The API uses 409 for a duplicate order, so the user sees an order that was not created.

```suggestion
if (error.status === 409) {
  throw new SubmitOrderError(error)
}
```
````

When the proposal replaces a block and cannot replace that single line, do not use a suggestion fence. Put the proposal in a normal fenced block and name the lines it replaces.

## 4. Publish on GitLab

Submit the review through the GitLab connector. Do not approve the merge request.

For findings on a changed line, submit a review. Each comment has the file, the body, and the new line or the old line. Set a suggestion only in the case above. A call takes at most 20 comments. Send further batches the same way. Put the summary on the last batch only. The summary is the verdict.

For a finding whose line is not in the diff, or if GitLab rejects the line position, post the same body as a note on the merge request. The body must already name the file and lines.

## 5. Reply in chat

Use the same body that was published. Order:

1. Strengths, from the reviewer.
2. Findings grouped **BLOCKER / CRITICAL**, **SHOULD FIX / MAJOR**, **SUGGESTION / CHORE**, then **NIT / COMMENT**. For each one, cite the range, then the published body.
3. Verdict:
   - Any **BLOCKER / CRITICAL** → not ready to merge.
   - **SHOULD FIX / MAJOR** and no blocker → merge after those fixes, unless the author and reviewer agree to defer them.
   - Only **SUGGESTION / CHORE** and **NIT / COMMENT** → ready to merge.

If there are no findings, skip the inline comments. Post the summary and reply with the strengths and the verdict.
