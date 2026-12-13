# AGENTS.md

Tiny Roc CLI app on `basic-cli`. `main.roc` holds the app header and `main!`; the solver, generator, puzzle types, validator, and SVG view are sibling `.roc` files in the repo root.

## Skills

- Load the `roc` skill (`.opencode/skills/roc/SKILL.md`) before writing Roc; it has current syntax and traps.

## Style

- Follow `.opencode/skills/roc/references/roc-style-guide.md` (loaded with the `roc` skill).
- Always as concise as possible without losing meaning. No needless
  explanation; let the code speak for itself.
- If there is nothing to explain, saying nothing is fine. The user will ask for explanations.

## Commands

```sh
roc check main.roc                            # type-check (CI truth, not the run's exit status)
roc test main.roc                             # top-level `expect`s in every imported module
roc fmt                                       # format, no config options
roc main.roc                                  # run
roc build --opt=dev --output=ortho main.roc   # build binary
```

Verify after changes with `roc check main.roc && roc test main.roc && roc fmt --check`. Zed tasks in `.zed/tasks.json` mirror these commands.

## Testing

- Tests are top-level `expect`s beside the code in each module; there is no test directory.
- `roc main.roc` writes `ortho.html` (gitignored) and retries generation in an unbounded loop until a unique puzzle appears; with the current 7×7 setup that took ~170 attempts. Do not treat that as a hang.

## Commits

- Start a new commit for every change. An empty undescribed commit is fine to
  use as the starting point.
- Always add commits on top of the last non-empty commit; an older one may not
  define the types your edit uses.
- Leave an empty undescribed commit on top when you finish.

## Gotchas

- Roc is pre-1.0 (`roc version` reports 0.1.0). Old Roc code online (alpha-4)
  will not compile: `\x ->` is `|x|`, `when/is` is `match`, `List.walk` is
  `List.fold`.
- Both platform bundle URLs in the `main.roc` header are pinned (basic-cli and
  roc-random); never invent or edit them. Bump only by copying a real release
  URL.
- Version control is Jujutsu (colocated `.jj` + `.git`). Use `jj`
  (`jj st`, `jj diff`, `jj describe`), not raw `git`.
- On a suspected compiler bug, report it and stop immediately; do not try to
  fix it or work around it, and leave the repository state unchanged.
