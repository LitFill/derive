# derive — agent notes

CLI that derives `show`/`eq`/`cmp`/`add` functions (+ operator wrappers) for
Koka types/structs from `// name.derive(...)` directive comments.
User docs and flags: `README.md`. Koka language quirks: `../KOKA.md`.

## Architecture

`app/main.kk` (dispatch, exit codes) → `app/cli.kk` (flag parsing)
→ `app/derive/process.kk` (scan file → match directives → reassemble;
byte-preserving source-to-source) → generators in `app/derive/`
(`syntax.kk` parser, `show/eq/cmp/add.kk`, shared helpers in `ast.kk`).

## Build & test

- Build: `nix build .#derive` (or `koki build`); binary in `./result/bin/derive`.
- Tests live **inside `flake.nix`** as shell checks (`derive-sample`,
  `derive-cli`) — there is no test directory. Run: `nix flake check`.
- `derive-sample` diffs generated output against the golden **byte-for-byte**
  and compiles the golden with `koka -c`. After any generator change,
  regenerate the golden with the freshly built binary:
  `./result/bin/derive -i sample.kk -o sample-derived.kk`.
- The `# koki:inputs` / `# koki:libs` marker regions in `flake.nix` are
  machine-managed (`koki add`/`koki remove`); do not hand-edit between them.

## Gotchas

- Version lives only in `flake.nix` (`version = "1.4.3"`); `app/version.kk`
  holds `@VERSION@`, substituted at build time. Bump flake.nix and tag.
- Generated matches must be **total** (trailing `_ -> Gt` / `_ -> False` /
  `_ -> arg1` arm): Koka compiles non-exhaustive matches that fail at runtime.
- Derived kinds are deduplicated per type (within and across directives);
  duplicates previously produced invalid duplicate definitions.
- `cmp` emits only the `(<=>)` operator; `<`, `<=`, `>`, `>=`, `==`, `!=` resolve generically via std `default/cmp` operators from `type/cmp` alone. Do not generate per-type comparison wrappers.
- Koka has no traits; dispatch is naming convention (`type/show`, `x.show`). Function/tuple-typed fields parse to an empty-name type sentinel — generators must never emit it as a type name.
- consult \~/Proyek/koka/KOKA.md document if ever unsure about koka.
