# ortho

A Roc nightly project for an "ortho" puzzle solver, on the [basic-cli](https://github.com/roc-lang/basic-cli) platform. Currently a scaffold: puzzle/cell/clue types and a `cell_at` lookup with `expect` checks; `main!` does nothing yet.

Requires a Roc nightly (`roc version`). The app names the platform bundle in `main.roc`, so nothing else needs installing.

```
roc check main.roc   # type-check
roc test main.roc    # run expect checks
roc fmt              # format
roc check main.roc && roc test main.roc && roc fmt --check   # verify all
roc main.roc         # run
roc build --opt=dev --output=ortho main.roc   # build a binary
```
