# Session handoff

> Status: Live | Newest entry first | Owner: Dmitri Larionov
> Written at the end of each piece of work, because session transcripts are not saved on this
> machine (workspace finding S-04, 2026-11-01). Read this, then `17-work-queue.md` (`NEXT`).

## 2026-12-06

**Done**

- 2026-11-30, comms (measure only, nothing changed): answered the workspace's question about the six
  agent worktrees that left `.claude/worktrees` on 2026-11-29 at 03:51 (`2026-11-30-02`). Claude
  Code's own retention sweep removed them inside this project's session; nothing unique was in them
  (L-58). The workspace accepted it on 2026-12-01 and moved the census baseline (`2026-12-01-01`).
- 2026-12-06, measured: the `MazeLab-LocalServers` task is Ready again (the owner re-enabled it, H-15
  done). Last result 0, heartbeat `up` every 15 minutes, 41920 answers 200.
- Docs: H-14 and H-15 updated, the AGENTS.md worktree line corrected, L-58 added.

**In progress:** nothing uncommitted.

**State to know**

- `main` is still `db40287`; promoting `develop` is the owner's.
- `gh` is still not logged in (H-16): reports say "CI not checked".
- Comms: nothing owed. `2026-11-22-01` (rule 13) was answered by `2026-11-29-01`, whose `re:` names
  it; the workspace's 12-01 note was unsure of that.
- H-14's branch half (12 merged branches) and the `F:`/`H:` worktree copies are optional and the
  owner's.

**Exact next step:** unchanged. On "proceed", take WI-06f slice f.2, M8 "Solving without a map".

## 2026-11-29

**Done**

- Comms: replied to both open `needs: action` messages (`2026-11-29-01` rule-13 audit,
  `2026-11-29-02` MazeLab task).
- Rule 13 (a status must not say OK about a measurement it did not take): five tools fixed,
  merged as `850d97f` (L-55). They are the `MazeLab-LocalServers` heartbeat and its off switch, the
  pre-push hook, the size gate, `check:viewports`, e2e server reuse and the CI knip step.
  Vitest, lint, knip, coverage and the commit hooks already complied. Root `pnpm typecheck` and
  `pnpm test` no longer use turbo.
- WI-06f slice f.1 ("Learn more" links) finished and merged as `db2a622`. The 2026-11-10 session
  had left it uncommitted with no handoff (L-57); it was committed first thing as `0605001`. Fixes:
  a test typecheck error, and link names spelled out (L-56). An e2e test now covers the module jump.
- Gate on `db2a622`'s tree: typecheck 5/5 packages; core 306, player 26, renderer 39, web 332;
  lint, knip and prettier clean; initial JS 158.0/250 kB gzip (7 initial, 56 lazy chunks).
  e2e: run 1 had 2 axe tests time out in `page.goto` on a cold server (29 passed, 106 s); the
  rerun passed 31/31 (54 s). Viewports: watch, race, explore and `learn#module-m8` all ok at 4 sizes.
- Replicas: F: and H: both present and pushed today (F: was absent on 11-25).

**In progress:** nothing uncommitted. The branch `chore/docs-wi06f-f1` holds this entry and the docs.

**State to know**

- The 41920 dev server runs: started by hand at 03:40 (pid 30764), and it answers on 127.0.0.1
  and 192.168.86.96 from this machine. The `MazeLab-LocalServers` task is still **Disabled**:
  `Enable-ScheduledTask` was refused by the permission classifier, so it is H-15 for the owner.
  Nothing restarts the server after a reboot until then.
- `gh` is not logged in, so CI results on GitHub cannot be read (H-16). Reports say "CI not
  checked".
- The preflight read OK on every row today (1 real-time AV engine, 1 watcher).
- Interaction screenshot script: `apps/web/.local/shot-learn-more.tmp.mjs` (ignored, kept).

**Exact next step:** on "proceed", take WI-06f slice f.2, M8 "Solving without a map" (wall
follower, Pledge, Tremaux on braided mazes; the island case). Probe the demo first (L-49, L-53),
prove every try-it in a test, and run the gate off Drive (L-54).

## 2026-11-01

**Done**

- WI-06e slice e.3 (M7) finished and merged: `develop` 751e794, pushed to GitHub and the F:/H:
  replicas. Lessons M7.1 "A* counts the cost so far" and M7.2 "Tuning the heuristic"; demo seeds
  re-chosen from the probe (the saved seed made A* and greedy tie, L-53); tests prove every try-it.
  WI-06e is DONE; WI-06f is NEXT.
- `MAZE_BUILD_DIR` / `MAZE_E2E_OUT` (chore, 1249756): the whole gate now runs with no build or
  test output under `D:\GDrive` (L-54; commands in AGENTS.md section 3).
- Gate: core 306, player 26, renderer 39, web 297; lint, knip, prettier clean; initial JS
  157.8/250 kB gzip; e2e 30/30 (52 s); viewports ok for the M7 lessons and `/learn` at 4 sizes.
- Comms: the only open message (2026-10-24-04, `needs: none`) needed nothing; a status note went
  to the workspace manager (2026-11-01-01).

**In progress:** nothing. No branch has unmerged work.

**State to know**

- The LAN dev server on 41920 is down (Drive restart); the workspace manager left it for the owner
  to restart. Checks used `vite preview` on 41921 instead, stopped afterwards.
- `node_modules` on `D:` is still the known breach (no dev-store method for this repo yet); no
  install was run. `apps/web/dist`, `test-results`, `playwright-report` are old (2026-10-18).
- The M7 probe is at `apps/web/.local/zz-probe-m7.tmp.test.ts` (ignored, kept).
- `git-push-replicas.ps1` can report H: `REJECTED` on a fast-forward; the cause is an intermittent
  `unpacker error` on H:, and a rerun pushes (L-54). Both replicas were 65/65 at the end.

**Exact next step:** on "proceed", take WI-06f (`proj-mgmt/17-work-queue.md`): M6, M8-M11 short
lessons with demos, "Learn more" links from Watch, Race and Explore via `docsSlug`, and a test that
every `docsSlug` resolves. Split it into slices (L-52); probe each demo first (L-49, L-53); run
the gate with the off-Drive variables (L-54).
