---
name: ci-check
description: Run the done-check through the Windows CI (check.yml) when this machine has no PowerShell, such as in a cloud session. Pushes the branch and reports the result of test-check.ps1 and check.ps1 from GitHub. Use before saying a task is done when powershell is not available.
argument-hint: "[branch, default: current branch]"
---

# Done-check via CI

The done-check (`scripts\check.ps1`) and its tests (`scripts\test-check.ps1`) need Windows PowerShell 5.1.
When `powershell` is missing (`command -v powershell` prints nothing), get the same result from the
`check` workflow in `.github/workflows/check.yml`, which runs both scripts on `windows-latest` for every
pull request. Use `gh api` (REST) for every GitHub call: it works both locally and in cloud sessions.

## Steps
1. **Branch.** Never run this on `main`. Commit the work on its branch first (small commits, per CLAUDE.md).
2. **Push.** `git push -u origin <branch>`. CI runs on pull requests, so make sure one exists:
   `gh api "repos/SoyPro12/research-agent/pulls?head=SoyPro12:<branch>&state=open" --jq '.[].number'`.
   If none, open one (draft is fine) or ask the user first if they did not ask for a PR.
3. **Wait.** Head commit: `git rev-parse HEAD`. If a PR-activity subscription tool is available, subscribe
   to the PR and end the turn: the CI result wakes you. Otherwise check
   `gh api repos/SoyPro12/research-agent/commits/<sha>/check-runs --jq '.check_runs[] | "\(.name) \(.status) \(.conclusion)"'`
   a few times with growing gaps (the job takes about 1-2 minutes). Do not poll in a tight loop.
4. **Result.**
   - `check success`: the done-check passed. Report it with the commit sha and the check-run link
     (`.check_runs[].html_url`), as the "command + output" CLAUDE.md asks for.
   - `failure`: get the log. Job id: `gh api repos/SoyPro12/research-agent/commits/<sha>/check-runs --jq '.check_runs[] | select(.conclusion=="failure") | .id'`,
     then `gh api repos/SoyPro12/research-agent/actions/jobs/<id>/logs | grep -E 'FAIL|PROBLEM|ERROR|cases passed' | head -40`.
     Fix the root cause, push again, and repeat from step 3. Never skip or weaken a check to get green.
5. A job gets at most one re-run (`gh api -X POST repos/SoyPro12/research-agent/actions/runs/<run_id>/rerun-failed-jobs`),
   and only when the log points outside this change. Never push an empty commit to start CI.
