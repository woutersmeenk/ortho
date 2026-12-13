# AGENTS.md

Tiny Roc nightly CLI app on the `basic-cli` platform. Everything lives in `main.roc`.

## Skills

- Load the `roc` skill (`.opencode/skills/roc/SKILL.md`) before writing Roc; it has current syntax and traps.

## Style

- Always as concise as possible without losing meaning. No needless
  explanation; let the code speak for itself.
- If there is nothing to explain, saying nothing is fine. The user will ask for explanations.

## Commands

```sh
roc check main.roc                            # type-check (CI truth, not the run's exit status)
roc test main.roc                             # top-level `expect` checks
roc fmt                                       # format, no config options
roc main.roc                                  # run
roc build --opt=dev --output=ortho main.roc   # build binary
```

Verify after changes with `roc check main.roc && roc test main.roc && roc fmt --check`.

## Commits

- Start a new commit for every change. An empty undescribed commit is fine to
  use as the starting point.
- Always add commits on top of the last non-empty commit; an older one may not
  define the types your edit uses.
- Leave an empty undescribed commit on top when you finish.

## Gotchas

- Roc is a pre-1.0 nightly (`roc version` = nightly-2026-11-15-…). Old Roc
  code online (alpha-4) will not compile: `\x ->` is `|x|`, `when/is` is
  `match`, `List.walk` is `List.fold`.
- The platform bundle URL + hash in `main.roc` is pinned; never invent or
  edit it. Bump only by copying a real release URL from roc-lang/basic-cli.
- Version control is Jujutsu (colocated `.jj` + `.git`). Use `jj`
  (`jj st`, `jj diff`, `jj describe`), not raw `git`.
- On a suspected compiler bug, report it and stop immediately; do not try to
  fix it or work around it, and leave the repository state unchanged.
- Zed tasks in `.zed/tasks.json` mirror the commands above.
