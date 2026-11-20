# ortho

A minimal Roc command-line app using the [basic-cli](https://github.com/roc-lang/basic-cli) platform.

Requires a Roc nightly (`roc version`). The app names the platform bundle in `main.roc`, so nothing else needs installing.

```
roc check main.roc   # type-check
roc test             # run expect checks
roc fmt              # format
roc main.roc         # run
roc build --opt=dev --output=ortho main.roc   # build a binary
```

## Zed

`.zed/tasks.json` defines `roc: run`, `roc: check`, `roc: test`, and `roc: fmt`. Press `cmd-shift-r` to pick one, then `cmd-alt-r` to rerun the last one. The tasks show their terminal output without taking focus, so `cmd-alt-r` keeps working after a run; `allow_concurrent_runs` also lets a rerun cancel the previous process.

For a direct shortcut, add this to your `~/.config/zed/keymap.json` (keymaps are user-global, not project-local):

```json
[
  {
    "context": "Workspace",
    "bindings": {
      "alt-r": ["task::Spawn", { "task_name": "roc: run" }]
    }
  }
]
```
