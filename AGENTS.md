# Rhumb Tiler

A vector tile builder written in [Blood](https://blood-lang.org/). There is no code yet; agree on a plan before adding any.

## Route

Read only what the task needs.

- **Where code goes:** [ARCHITECTURE.md](ARCHITECTURE.md). Read it before adding a file or package.
- **Writing Blood:** the [Blood skill](https://github.com/anomalyco/blood/blob/v0.0.19/skills/blood/SKILL.md), [style guide](https://github.com/anomalyco/blood/blob/v0.0.19/docs/blood-style.md), and [compiler errors and fixes](https://github.com/anomalyco/blood/blob/v0.0.19/skills/blood/references/traps.md). Offline: `blood guide`.
- **Finding code:** `blood map` and `blood show`. Do not write file or function lists into docs.
- **Merging:** [pull-requests.yml](.github/workflows/pull-requests.yml).

## Pins

- **Compiler:** Blood `v0.0.19`, `blood-0.0.19-linux-x86_64.tar.gz`, SHA-256 `1ed9c1a22f26a5de04901a0cd2ac4e5dc86fc74dc1151231d30cc01f88a1b9c8`. It needs Linux or WSL2, Clang 16+, and glibc 2.27+.
- **Compatibility target:** `felt/tippecanoe` `2.79.0` (commit `68ab8dcc229f95b8b25877697d5e8d66783af503`).

## Size and shape

`scripts/guardrails.sh` enforces these. There is no exceptions list: split the code instead of raising a limit.

| What | Warns above | Fails above |
| --- | --- | --- |
| Source file | 500 lines | 800 lines |
| Test file | 1,000 lines | 1,500 lines |
| Non-test `.blood` files in one folder | 15 | 25 |
| `AGENTS.md` | | 8 KiB |
| Any file | | 256 KiB |

- One concept per file, named for it. No `util`, `helpers`, `common`, `misc`, or `shared`.
- Three files that share a prefix (`clip_*.blood`) move into a folder (`clip/`).
- Before adding to a file that already warns, split out the part you are changing, in its own pull request.
- Split functions longer than about 60 lines.
- Tests go beside the code, in `<name>_tests.blood`.
- When a folder has traps of its own, give it a short `AGENTS.md`.

## Rules

- Work from Tippecanoe's documentation, command-line behavior, and test output. Do not copy or translate its source; choose the method that suits Blood.
- If code closely follows someone else's code or algorithm, credit it in `THIRD-PARTY-NOTICES.md` in the same pull request.
- Correct output comes before speed: a benchmark counts only when the compatibility tests pass for the same options.
- Measure before optimizing, and keep only changes that measure faster.
- Keep one way to do each thing. When you replace something, delete the old version in the same pull request.
- Keep changes small, and keep `main` working.
- Ask before adding dependencies, vendored code, or test data.
- Keep downloads, toolchains, and test checkouts in `.cache/`, which git ignores.

## Blood notes

- In `f(p, g(mut p))`, `f` can receive `p` after `g` changes it. Copy `p` first.
- `std.os.args()` leaves out the program name. Use `std.os.argv0_bytes()`.
- Tile size limits depend on compressed size, so compare `std.compress` with zlib before relying on it.

## Before you finish

1. Run `scripts/guardrails.sh`. If you changed it, also run `scripts/guardrails_test.sh`.
2. Once there is code, run `blood check`, `blood lint`, and `blood test`. These run locally; there is no test CI.
3. If you moved a boundary, update `ARCHITECTURE.md` in the same pull request.

In a new clone, run `git config core.hooksPath .githooks` once so the guardrails run before every push.

## Pull requests

- Only `swork1` and the Google Labs Stitch app can open pull requests or create branches.
- GitHub squash-merges a pull request by itself once the required checks pass. Open a draft to hold one back.
- If a pull request conflicts with `main`, merge `main` into it and fix the conflict. An hourly job leaves a reminder.

## This repo is public

Pushed history stays public. Keep these out of commits, pull requests, and issues:

- secrets, tokens, and credentials;
- personal details, home folder paths, and machine names;
- session IDs, chat logs, and private notes;
- the names or details of private projects;
- raw logs, benchmark dumps, and build output.

The guardrails catch common cases in files and commits, but not in pull request or issue text. To block more words, list them one per line in `.git/info/private-words`, which git never commits.
