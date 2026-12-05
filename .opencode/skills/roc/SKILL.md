---
name: roc
description: >-
  Write, run, test and set up current Roc (nightly) programs, including app headers, effects, Try
  errors, platforms and the CLI workflow. Use when the user asks to create a Roc app, write or fix
  .roc code, choose a Roc platform, or scaffold a Roc project.
---

# Roc

Roc is pre-1.0 and ships as nightlies. Work from the installed compiler and the platform's release
docs, not from memorised syntax: much of the older Roc code online no longer compiles.

Follow the [Roc style guide](references/roc-style-guide.md) when writing Roc. It is copied from a
gist by lukewilliamboswell and goes beyond what the compiler enforces.

## Workflow

1. Check `roc version`. If `roc` is missing, install the latest nightly from
<https://github.com/roc-lang/nightlies/releases/latest> and put its extracted folder on `PATH` (see
<https://www.roc-lang.org/install/>). On macOS, clear quarantine once with `xattr -d
com.apple.quarantine roc` inside the extracted folder.
2. Pick a platform before writing I/O code. Use the headerless Echo platform for tiny experiments,
`basic-cli` for command-line apps, or a graphical platform such as `roc-ray` or `roc-gui`. Copy the
platform URL verbatim from the platform's latest release or its examples zip; never invent the
version or hash. For setup details, read `references/setup.md`.
3. Write `main.roc`. A minimal headerless app is:

```roc
main! = |_args| {
    echo!("Hello, World!")
    Ok({})
}
```

4. Verify in this order: `roc check main.roc`, `roc test` (top-level `expect`s), `roc fmt` (no
config options), then `roc main.roc` or `roc build --opt=dev --output=my-app main.roc`. Roc may run
and print diagnostics but still exit nonzero on type errors, so CI must use `roc check` rather than
relying on the run's exit status.
5. Look stdlib signatures up at <https://roc-lang.org/docs/main/> and trust them; `roc check` is the
truth. The binary ships no stdlib source, so don't search the filesystem for it. Don't probe APIs
with throwaway files unless `roc check` reports an error.

## Current syntax

- Functions are values: `|x| x + 1`, zero-arg `|| 42`. A function body is one expression; `{ ... }`
makes it a block whose last expression is the result. Constants use `name = value`; reassignable
vars use `var $count = 0` and can only be reassigned in the function that declared them.
- Effectful functions end in `!` and use `=>` in annotations; pure functions use `->`. All I/O comes
from the platform (for example `pf.Stdout`), never the standard library. An app's `main!` ends with
  `Ok({})`.
- Blocks contain statements (`for`, `while`, `break`, declarations, `return`, `crash`, `expect`,
`dbg`) plus a final expression. `crash` is for unreachable or unrecoverable states; use `Try` for
recoverable errors. `expect` is a development check and is skipped in `roc --opt=speed`; `dbg` may
print at compile time or to stderr.
- Strings interpolate as `"Hello, ${name}"`; interpolated expressions must already be strings, so
use `name.to_str()` for numbers. Booleans are `Bool.True` / `Bool.False`. Comments use `#`, doc
comments `##`.
- `if` is an expression and always needs `else`: `if str.is_empty() "n/a" else str`. Branches can be
  blocks.
- Collections: lists `[1, 2, 3]`, tuples `("Roc", 1)`, records `{ name: "Sam", age: 30 }`. Copy a
record with `{ ..person, age: 31 }`; destructure with `{ name, age } = person`.
- Method calls are static dispatch: `animals.len()` is `List.len(animals)`. Do not use `|>` when
static dispatch can be used; use `|>` for ordinary functions in a pipeline.
- `match` does pattern matching on lists, records, tuples and tags, e.g. `match xs { [first, ..] =>
first, [] => 0 }`. Prefer explicit cases over `_ =>`: matches on known types are checked for
exhaustiveness, and a redundant `_` warns. Patterns support `..`, `.. as tail`, literals and `if`
guards; alternatives use `|`.
- Tags make mixed lists possible: `[Bird("eagle"), Number(1)]`. `Try(a, b)` is shorthand for
`[Ok(a), Err(b)]`; there is no null. Handle failures with `Ok(val) => ...` / `Err(Problem) => ...`,
`.ok_or(fallback)`, `??` for a default, or `?` to early-return an `Err` from a `Try`-returning
  function.
- Types are inferred; annotations are optional but checked. Write `name : Str`, `integers :
List(I64)`, `average : Dec, Dec -> Dec`, `read! : Path => Try(Str, ReadErr)`. Lowercase type
variables are generic; `where [a.to_str : a -> Str]` constrains a method. Use `:=` for a nominal
type and `::` for an opaque one.
- Numbers default to `Dec` (128-bit fixed point), so `0.1 + 0.2 == 0.3` is `True`. Explicit types
include `I64`, `U64`, `F32`, `F64`; annotate or use literals like `5.U64`.
- Multi-line strings start each line with `\\`. `||` is a zero-arg function, `or` / `and` / `!` are
the boolean operators.

## Traps from older Roc code

`when ... is` became `match { }`; `\x -> ...` became `|x| ...`; `List.walk` became `List.fold`;
`Task` and `Result` gave way to platform effects and `Try`; `main =` became `main! =`; `if x then y
else z` became `if x y else z`. Do not copy an alpha-4 example into current code. Compare
<https://github.com/roc-lang/roc/blob/main/test/echo/all_syntax_test.roc> when porting.

## Before finishing

- `roc check` and `roc test` are clean; the app header points at a real released bundle URL; `roc
fmt` has been applied.
- Effectful calls come from the platform's API reference, not memory; check it once and trust it. No
extra API checks when `roc check` passes.
