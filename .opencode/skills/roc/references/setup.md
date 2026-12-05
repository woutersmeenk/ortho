# Setting up a new Roc program

Load this when starting a Roc project, choosing a platform, or working on one of Luke
Williamboswell's Roc repos (roc-ray, roc-gui, roc-blueprint, and similar).

## Toolchain

- Roc is distributed as nightlies: <https://github.com/roc-lang/nightlies/releases/latest>. Install
the latest one, put the extracted folder on `PATH`, and confirm with `roc version`.
- macOS needs `xattr -d com.apple.quarantine roc` once after download; Windows needs the folder
containing `roc.exe` on `Path`.
- There is no `roc init` (still an open feature request). A new app is a directory with a `main.roc`
and, for real apps, an app header.
- Platforms name the nightly they were built and tested with in their release notes ("Built and
tested with Roc ..."). Use the latest nightly first; if platform modules fail to compile, use the
nightly named in the release notes and report the mismatch.
- For CI, use `roc-lang/setup-roc` with an explicit nightly when the build must be reproducible.
Application code itself does not name a compiler.

## App layout

An app header declares the platform bundle by URL. The shorthand before `platform` becomes the
namespace for its modules.

```roc
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

import pf.Stdout

main! = |_args| {
    Stdout.line!("Hello, World!")?
    Ok({})
}
```

The URL above is an example, not a latest-version guarantee. Fetch the current release URL from the
platform's README or release page. The easiest reliable route is to download the platform's examples
archive: its `main.roc` headers already point at the matching bundle. A local path such as
`"../../platform/main.roc"` is only for platform contributors working from a checkout.

Other platforms follow the same pattern (copy the exact header from their docs):

- roc-ray, 2D games and visual tools: `app [Model, program] { rr: platform "..." }`, with `import
rr.App`, and `program = { init!, update!, render! }`. State lives in `Model`; `update!` receives
`App.Input(Msg)` and `App.Io`, `render!` receives a `Draw.Frame`. Escape quits by default. Docs:
<https://lukewilliamboswell.github.io/roc-ray/> and
  <https://github.com/lukewilliamboswell/roc-ray/blob/main/docs/getting-started.adoc>.
- roc-gui, widget-based desktop apps: `app [State, main] { pf: platform "..." }`, with `import
pf.Gui`, a `render : State -> Gui.Elem(State)` and `main : Gui.Program(State)`. Docs:
  <https://github.com/lukewilliamboswell/roc-gui/blob/main/docs/getting-started.adoc>.
- Headerless apps (no header, built-in Echo platform, unqualified `echo!`) are fine for tutorial
snippets but intentionally minimal.

## Luke's conventions

- Applications name a released platform and nothing else. No compiler pin, no vendored host, no
Blueprint files in a plain app.
- Two compilers are kept separate in platform repos: bare `roc` is the latest nightly and compiles
the platform, examples and tests; `roc-stable` is a pinned nightly used only by scripts. Never swap
  them.
- Platform repos use `roc-blueprint` with `Blueprint.roc` (dependencies, dev shell, tasks) and
`Blueprint.lock` (per-system digests). Enter with `blueprint shell`, verify with `blueprint run
check`, and refresh with `blueprint update`. Native toolchains are supplied by Nix, Zig, or Rust
according to the platform.
- Build with an explicit output name: `roc build --opt=dev --output=my-app main.roc`, then run
`./my-app`. Pass `--host-help` to the binary to see native host options.
- Capabilities are off by default. Options such as `--host-cap-process local-shell` grant
development/automation authority; they are not user consent, so do not rely on them for production
permission flows.
- Prefer the platform's official examples over generating app scaffolding by hand: they demonstrate
the current header, state shape, and effect signatures.

## Verification for a new app

1. `roc version` matches the platform's stated nightly (latest first, pinned only on failure).
2. `roc check main.roc` passes. Type errors do not reliably stop `roc` from running code.
3. `roc test` passes any top-level `expect`s; test-only files need no `main!` or header.
4. `roc fmt` applied; never hand-configure formatting.
5. `roc build --opt=dev --output=my-app main.roc` produces a binary that starts with the expected
window or CLI output.
