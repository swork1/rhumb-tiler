# Rhumb Tiler

A vector tile builder written in [Blood](https://blood-lang.org/). There is no code yet; agree on a plan before adding any.

## Pins

- **Compiler:** Blood `v0.0.19`, `blood-0.0.19-linux-x86_64.tar.gz`, SHA-256 `1ed9c1a22f26a5de04901a0cd2ac4e5dc86fc74dc1151231d30cc01f88a1b9c8`. It needs Linux or WSL2, Clang 16+, and glibc 2.27+.
- **Compatibility target:** `felt/tippecanoe` `2.79.0` (commit `68ab8dcc229f95b8b25877697d5e8d66783af503`).

## Rules

- Work from Tippecanoe's documentation, command-line behavior, and test output. Do not copy or translate its source; choose the method that suits Blood.
- If code closely follows someone else's code or algorithm, credit it in `THIRD-PARTY-NOTICES.md` in the same pull request.
- Correct output comes before speed: a benchmark counts only when the compatibility tests pass for the same options.
- Keep changes small, and keep `main` working.
- Ask before adding dependencies, vendored code, or test data.
- Run `blood check`, `blood lint`, and `blood test` before finishing. Tests run locally; there is no test CI.
- Keep downloads, toolchains, and test checkouts in `.cache/`, which git ignores.

## Blood notes

- In `f(p, g(mut p))`, `f` can receive `p` after `g` changes it. Copy `p` first.
- `std.os.args()` leaves out the program name. Use `std.os.argv0_bytes()`.
- Tile size limits depend on compressed size, so compare `std.compress` with zlib before relying on it.

## Pull requests

- Only `swork1` and the Google Labs Stitch app can open pull requests or create branches.
- When deployed, the poller in `ops/auto-merge/` squash-merges any non-draft pull request with no failing checks. Open a draft to hold one back.

## This repo is public

Pushed history stays public. Keep these out of commits, pull requests, and issues:

- secrets, tokens, and credentials;
- personal details, home folder paths, and machine names;
- session IDs, chat logs, and private notes;
- the names or details of private projects;
- raw logs, benchmark dumps, and build output.
