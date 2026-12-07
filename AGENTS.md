# Maze Lab - Agent Rules

<!-- workspace-comms-pointer: see D:\GDrive\proj-mgmt\comms\README.md -->

> **Workspace channel.** Anything that crosses a project boundary — a harness rule that does not
> fit, a shared-machine or Google Drive problem, a git or storage finding other projects should
> hear — goes to the workspace manager as one dated file in
> [`D:\GDrive\proj-mgmt\comms\maze-generation-algo-react-typesript-p5\`](file:///D:/GDrive/proj-mgmt/comms/maze-generation-algo-react-typesript-p5/)
> (format in the README; never edit a file the other side wrote). At the start of a session, read
> what is addressed to you: `py -I D:\GDrive\proj-mgmt\comms\scripts\comms_index.py --for maze-generation-algo-react-typesript-p5`

Read this first in every session. It is the working agreement for any coding agent (Claude Code,
Codex, Antigravity, subagents) in this repo. The workspace-wide rules in `D:\GDrive\AGENTS.md`
also apply (never delete files on Google Drive, secrets only via environment variables, give
`file:///` links).

## 1. Where things are

| What                  | Where                                                                                    |
| --------------------- | ---------------------------------------------------------------------------------------- |
| Plan, decisions, ADRs | `proj-mgmt/README.md` (decision register D-01..D-20), `proj-mgmt/adr/`                   |
| **Next work**         | `proj-mgmt/17-work-queue.md` - the ordered queue; the item marked `NEXT` is the next one |
| Lessons learned       | `proj-mgmt/18-lessons-learned.md` - read before planning; append after each work item    |
| Owner-only actions    | `proj-mgmt/16-human-actions.md` (`develop` -> `main`, keys, cloud accounts)              |
| Engine (pure TS)      | `packages/core` - grid, RNG, generators, solvers, trackers, metrics, editing, race       |
| Playback              | `packages/player` - StepPlayer (play/pause/step/seek/stepBack/restart), narrator         |
| Rendering             | `packages/renderer` - port + `canvas2d`, `three` (3D/first person), `dom` (a11y)         |
| UI kit                | `packages/ui` (Radix + Tailwind v4)                                                      |
| App                   | `apps/web` - `/play /watch /race /build /learn /explore /explore/compare`                |
| Learn content         | `apps/web/src/content/learn` (curriculum, lessons), `apps/web/src/learn` (demo models)   |
| Original app          | `apps/legacy` - frozen, read-only, not in the workspace                                  |
| Original brief        | `next.md` (historical; the live queue is `proj-mgmt/17-work-queue.md`)                   |
| Local ports           | block 41920-41939 in `D:\GDrive\proj-mgmt\inventory\local-ports.md` (see section 3)      |

## 2. "Proceed to the next work item"

When the owner says this (or runs `/next-item`):

1. Read `proj-mgmt/17-work-queue.md`, take the item marked `NEXT`. Read
   `proj-mgmt/18-lessons-learned.md`. Check the item's "Blocked by" against
   `proj-mgmt/16-human-actions.md`; if blocked, say so and take the next unblocked item.
2. Branch `feat/<slug>` (or `fix/`, `chore/`) from `develop` - always `develop`, for every branch.
3. Implement to the item's acceptance criteria. Keep the scope of the item. An item that spans
   several modules or demo kinds is split into slices (`d.1`, `d.2`, ...), each taken through
   steps 4-5 on its own branch; after each merge, note the slice in the project-state memory
   before starting the next (L-52).
4. Pass the Definition of Done (section 4), including the phone-width check.
5. Merge `--no-ff` into `develop` and push `develop` (`git push origin develop`). **Never touch
   `main`**: the owner promotes `develop` -> `main` (owner's rule, 2026-10-12).
6. Update the queue (item -> `DONE` with date and commit, next item -> `NEXT`), append lessons,
   refresh the project-state memory, push `develop` again, and report.

## 3. Commands

Node 22 comes from **fnm** and is not on PATH by default:

```bash
# Git Bash
eval "$(fnm env --shell bash)"; export PATH="$APPDATA/npm:$PATH"
# PowerShell
$env:Path = "$(fnm env --json | ConvertFrom-Json | Select-Object -ExpandProperty FNM_MULTISHELL_PATH);$env:Path"
```

```bash
pnpm install                                   # also installs git hooks (lefthook)
pnpm typecheck                                 # TS 7 strict, all packages, one at a time
pnpm --filter @maze/<core|player|renderer|web> test
pnpm lint                                      # 0 problems: every rule is an error (WI-05)
pnpm --filter @maze/web build                  # includes the bundle-size gate
pnpm --filter @maze/web e2e                    # Playwright + axe, builds and serves on :41922
pnpm --filter @maze/web check:viewports -- play build   # phone/tablet/desktop/wide screenshots +
                                               # overflow + page errors (no leading slash in Git Bash)

# Off Google Drive (3a): build, size gate, preview and e2e output in the scratchpad on C: (L-54)
MAZE_BUILD_DIR=<scratch>/web-dist pnpm --filter @maze/web build
MAZE_BUILD_DIR=<scratch>/web-dist MAZE_E2E_OUT=<scratch>/e2e pnpm --filter @maze/web e2e
pnpm typecheck; pnpm test                        # root scripts: one package at a time, no turbo cache
```

Ports: block **41920-41939** (registered in `D:\GDrive\proj-mgmt\inventory\local-ports.md`):
41920 LAN dev server, 41921 `vite preview`, 41922 e2e, 41923 responsive-preview harness.

The dev server **stays running** on **http://192.168.86.96:41920**
(owner's call, 2026-10-03): the `MazeLab-LocalServers` scheduled task starts it at logon and
re-checks every 15 minutes (`scripts/run_local_servers.ps1`; starts what is down, never kills).
Do not start another dev server; use that one. Logs: `.local/logs/local-servers/`.

Exit codes mean measurements (workspace rule 13, L-55). The task: 0 up (HTTP 200 just now),
75 deferred (busy `D:` or a fresh boot; three in a row exit 1), 1 down, 2 unknown, one line per
run in `heartbeat.jsonl`. The size gate and `check:viewports` exit 2 (NOT MEASURED) when they had
nothing to measure; `pnpm size` on its own exits 2 (STALE) for a build older than the sources.
e2e never reuses a server already on 41922.

```bash
# Abort (removes the task and stops everything on 41920-41939):
powershell -ExecutionPolicy Bypass -File scripts/register_local_servers.ps1 -Unregister
# Re-enable:
powershell -ExecutionPolicy Bypass -File scripts/register_local_servers.ps1
```

## 3a. Shared machine - workspace harness

This project runs on a shared machine. The workspace harness at `D:\GDrive\AGENTS.md` (section 0)
takes precedence over local convenience, and defines:

- **Ports** - claim a block in `D:\GDrive\proj-mgmt\inventory\local-ports.md` before binding.
  Never use common defaults (3000, 4173, 4200, 5173, 8080...). Bind `127.0.0.1` unless LAN
  exposure is deliberate and recorded (ours is: 41920, the owner's phone/tablet testing).
- **Resources** - ceilings and pacing in `D:\GDrive\proj-mgmt\inventory\local-resources.md`.
  Never drive a resource to 100%; a slower batch beats a burst. `D:` is a 7200 rpm HDD behind
  three real-time antivirus engines: every file touch is scanned three times.

Before a heavy job (full test suite, `build`, `e2e`, `check:viewports`, `pnpm install`, a
repo-wide search):

```powershell
powershell -ExecutionPolicy Bypass -File D:\GDrive\proj-mgmt\inventory\scripts\preflight-resources.ps1
```

- The script exits 1 while any standing breach exists, so read its table, not the exit code
  (L-36).
- A **transient** breach (D: active time or response, CPU, free RAM) means **wait**, not
  "proceed carefully". Re-check in a few minutes.
- A **standing** breach (antivirus engine count; dev-server/watcher count, which our always-on
  41920 server adds to) is the owner's to fix: note it in the report and keep going with the
  pacing rules below.
- Pacing: run the gate steps **one at a time** (never e2e next to `check:viewports` or a second
  suite); prefer one file or package over the whole suite while iterating; scratch, logs and
  temp output go to the session scratchpad on `C:`, not `D:`. A timeout seen while another heavy
  job ran is load, not a regression (L-32).

### What stays off Google Drive (workspace rule, 2026-10-31)

`D:\GDrive` is the owner's mirrored My Drive; Drive for desktop cannot exclude a folder, and one
project's agent worktrees (about 350,000 files) stalled every project's cloud backup for three
weeks. Rule: [`D:\GDrive\proj-mgmt\docs\what-stays-off-google-drive.md`](file:///D:/GDrive/proj-mgmt/docs/what-stays-off-google-drive.md).

- **No agent worktrees inside `D:\GDrive`.** Never start a subagent with `isolation: worktree`
  in this repo and never `git worktree add` under it; subagents work in the main checkout on their
  own branch, committing after every fix. If isolation is ever needed, the worktree goes on `C:` or
  `F:\ai\`. The six old ones in `.claude/worktrees/` were removed on 2026-11-29 by Claude Code's
  own retention sweep; nothing unique was in them (L-58).
- **No `node_modules`, build output, caches or virtual environments** (`dist`, `build`, `.turbo`,
  `.cache`, `coverage`, `test-results`, `.venv`, `__pycache__`) created inside `D:\GDrive`. The
  existing `pnpm` install is a known breach until the workspace decides the method
  (`D:\GDrive\proj-mgmt\features\node-modules-off-drive.md`): do not run `pnpm install`, `build`,
  `e2e` or `check:viewports` without saying so in comms first.
- Before anything that would put more than ~1,000 new files under `D:\GDrive`, write to the
  workspace channel first. `.git` stays where it is (packed, `gc.auto 0`).

## 4. Definition of Done for a work item

- [ ] Typecheck clean; all package tests pass; new behaviour has tests (core: property tests for
      invariants; web: RTL with the fake renderer factory in `apps/web/src/test/fakeRenderer.ts`).
- [ ] `pnpm lint` and `pnpm knip` clean; build passes the size gate; e2e all green (28+; add a
      journey when a route or major flow is added). A timeout on a slow run (> 1.5 min) is rerun
      once before it counts as a failure; report both runs.
- [ ] Checked in a real browser at **phone (390px), tablet (820px) and desktop (1280px+)** with
      `check:viewports` (and look at the screenshots): no page-level horizontal overflow, the page
      scrolls on phones, controls reachable by touch, **nothing covers the maze** on phones.
- [ ] Accessible: labelled controls, keyboard path, live-region status for state changes.
- [ ] Docs: queue item updated; ADR/plan touched if a decision changed; lessons appended.

## 5. Conventions

- Branch model: every branch starts from `develop`; agents merge `feat/*`, `fix/*`, `chore/*`
  into `develop` (`--no-ff`) and push `develop`; only the owner merges `develop` -> `main`.
  `master` is the old default and stays untouched.
- Conventional commits with a **lower-case subject** (`feat(play): run maze ...`, not `Run Maze`);
  body lines <= 120 chars (commitlint). End messages with the attribution trailer from the
  session's system instructions. Never skip hooks; fix what they report.
- Dependency rule: `packages/*` never import `apps/*`; `@maze/core` has zero runtime deps, no DOM,
  no `Math.random` (lint enforces). Algorithms are ES generators yielding `Step`s with a seeded
  `Rng`; determinism is what makes rewind (replay) and sharing exact.
- New algorithms: one file + registry entry; the shared property suite and the UI pick it up.
- Layout: pages use `apps/web/src/layout/Workspace.tsx` + `Section.tsx` (phone column, tablet
  grid, desktop side column, wide three columns). Canvases get `pageScroll` on touch layouts.
- Controls never sit on top of the maze on phones/tablets: use the maze tools widget
  (`routes/tools/MazeTools.tsx`, a row below the maze; floating and draggable on desktop) or an
  in-flow bar below the canvas (`RunBar`, `RideAlongBar`, `TreeControls`). Every action has a
  tooltip with its shortcut.
- Shared viewing modes: 2D / 3D / Tree (`maze/treeView.ts`), Ride along (`maze/rideAlong.ts`) and
  Run Maze runs (`core/run.ts`) are derived from steps or moves, so rewind/undo is exact replay.

## 6. Gotchas (details and causes in `proj-mgmt/18-lessons-learned.md`)

- Push only `develop` (never `main`, `master` or tags). If the auto-mode classifier blocks a
  push, report it and leave it to the owner (L-03). Google Drive sometimes locks
  `.git/objects`: retry git writes after ~2 s.
- The `.git` is ours to manage (owner's decision, 2026-10-24): keep `gc.auto 0`
  (`git config --get gc.auto` prints `0`); commit before Google Drive for desktop restarts; the
  replicas `backup-f` / `backup-h` (`F:` and `H:\git-remotes\<repo>.git`) are pushed daily by the
  workspace task. `git gc` only while Drive is off or settled, plain (no `--aggressive`, no
  `--prune=now`), after a robocopy of `.git`. Never `--mirror`, never `--force`.
- Commit hook runs `eslint --fix` + `prettier --check` on staged files. If it fails or reports
  "conflict while merging unstaged changes": `pnpm exec prettier --write <staged files>`,
  `git add` them fully, commit again.
- The pre-push hook measures exactly what you push: HEAD must be the pushed ref and the tree
  clean, or it refuses (NOT MEASURED). Push `develop` from `develop` after committing.
- typescript-eslint cannot use TS 7, so the lint toolchain pins TS 6 inside `packages/config`.
  No `baseUrl` in tsconfigs (TS 7).
- React StrictMode double-mounts in dev: objects disposed in an effect cleanup must be revivable
  (see `CompareController.revive`).
- Visually hidden (`sr-only`) text is absolutely positioned: give scroll containers `relative`
  or it escapes and makes the page overflow. Never `scrollIntoView` inside a page that scrolls.
- Max **two** parallel subagents; each must commit after every fix (rate limits killed six
  concurrent agents twice before any commit).
- Windows Python cannot read Git Bash `/tmp`; use the session scratchpad for temp files.
- Write multi-line patch scripts to the scratchpad and run them as files; long inline heredocs
  break the shell, and Python string escapes (`\r`, `\f`) corrupt Windows paths (use the Edit
  tool or `chr(92)`, then grep for control characters).
- The LAN dev server on 41920 is always on (`MazeLab-LocalServers` task); never start another dev
  server. Git Bash rewrites `/route` arguments into Windows paths: pass routes without the slash.
- The workspace is prettier-clean (`pnpm exec prettier --check .`; legacy, planning docs and the
  lockfile are in `.prettierignore`). Keep it so: format the files you touch.
- Ignore patterns must be anchored (`/build/`, not `build/`): a bare `build/` hid the Build
  editor source from git, ESLint and prettier (L-37). New pages are lazy routes (L-40).
- jsdom never loads images and has no layout: anything awaiting media needs a timeout fallback;
  tests needing sizes stub `clientWidth`/`offsetWidth` (see `routes/tools/tools.test.tsx`).
- A second surface for the same action (toolbar + maze tools) makes loose queries ambiguous:
  scope RTL/Playwright queries to their container (`within(toolbar)`).
- Interaction screenshots taken right after a tap catch CSS transitions mid-way: wait ~400 ms,
  and print the element's attributes and computed style before "fixing" a look (L-47).
- Numbers in lessons (thresholds, messages, quiz answers) come from a probe on the real demo:
  a temp `src/learn/zz-probe-*.tmp.test.ts` that writes to the scratchpad, then moved (never
  deleted) to `apps/web/.local/`. Print 1-based step counts (L-49).
- A new step verb: add it to `steps.ts` and let the exhaustive maps (`describe.ts`, trackers,
  pseudo-code `Record`s) tell you where else it goes; derive id unions from one list (L-50).
- `setTimeout` return types depend on which lib (DOM/Node) TypeScript sees first: never rely on
  them (`Number(setTimeout(...))` or `ReturnType<typeof setTimeout>`).
