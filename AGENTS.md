# Rhumb Tiler

A vector tile builder. Language: [Blood](https://blood-lang.org/). Agree on a plan before adding an app or a package.

## Route

Read only what the task needs.

- **Where code goes:** [ARCHITECTURE.md](ARCHITECTURE.md). Read it before adding a file or package.
- **Writing Blood:** the [Blood skill](https://github.com/anomalyco/blood/blob/v0.0.29/skills/blood/SKILL.md), [style guide](https://github.com/anomalyco/blood/blob/v0.0.29/docs/style.md), and [compiler errors and fixes](https://github.com/anomalyco/blood/blob/v0.0.29/skills/blood/references/traps.md). Offline: `blood guide`.
- **Commands:** `scripts/setup-blood.sh` installs the compiler as `.cache/bin/blood`. `scripts/check.sh` runs every check that needs no Tippecanoe. `scripts/compat.sh` runs Tippecanoe's tests against our programs. `bench/compare.sh` times them on made-up data, small unless you add `--size`, and [benchmark.yml](.github/workflows/benchmark.yml) runs it on GitHub with large data, only by hand. To time a change against `main`, run [time-a-change.yml](.github/workflows/time-a-change.yml) on its branch, or `bench/compare.sh --before origin/main`.
- **Finding code:** `blood map` and `blood show`. Do not write file or function lists into docs.
- **Merging:** [pull-requests.yml](.github/workflows/pull-requests.yml).

## Pins

`scripts/pins.sh` holds the exact versions and hashes. Change them only there, in their own pull request.

- **Compiler:** Blood 0.0.29, on Linux or Windows, x86-64. Blood calls its Windows version experimental.
  - **Linux:** glibc 2.27+. If there is no Clang 16+ with lld, the setup script unpacks one with apt.
  - **Windows:** Git, LLVM's Clang with lld, and the Visual Studio C++ tools with a Windows SDK. Run the scripts in Git Bash.
  - `scripts/compat.sh` and `bench/compare.sh` need Linux or WSL2, because Tippecanoe does.
- **Compatibility target:** `felt/tippecanoe` 2.79.0.

## Size and shape

`scripts/guardrails.sh` enforces these. There is no exceptions list: split the code instead of raising a limit.

| What | Warns above | Fails above |
| --- | --- | --- |
| Source file | 500 lines | 800 lines |
| Test file | 1,000 lines | 1,500 lines |
| `.blood` files in one folder, without tests and `package.blood` | 15 | 25 |
| `AGENTS.md` | | 8 KiB |
| Any file | | 256 KiB |

- One concept per file, named for it. No `util`, `helpers`, `common`, `misc`, or `shared`.
- Three files that share a prefix (`clip_*.blood`) move into a folder (`clip/`).
- Before adding to a file that already warns, split out the part you are changing, in its own pull request.
- Split functions longer than about 60 lines.
- Tests go beside the code, in `<name>_tests.blood`.
- When a folder has traps of its own, give it a short `AGENTS.md`.

## Rules

- Work from Tippecanoe's documentation, command-line behavior, test output, and source code. Do not copy or translate its source; choose the method that suits Blood.
- If code closely follows someone else's code or algorithm, credit it in `THIRD-PARTY-NOTICES.md` in the same pull request.
- Correct output comes before speed: a benchmark counts only when the compatibility tests pass for the same options.
- Measure a change against `main` with `time-a-change.yml`, and keep only changes that measure faster by more than the times are unsteady.
- **No Python.** Write tools in Blood, or in Bash when they are small. The guardrails check this.
- Keep one way to do each thing. When you replace something, delete the old version in the same pull request.
- Keep changes small, and keep `main` working.
- Ask before adding dependencies, vendored code, or test data.
- Keep downloads, toolchains, and test checkouts in `.cache/`, which git ignores.

## Blood notes

- On Linux, linking needs LLVM's `lld`. GNU `ld` fails with "TLS definition mismatches non-TLS reference". The setup script handles this.
- In `f(p, g(mut p))`, `f` can receive `p` after `g` changes it. Copy `p` first.
- `std.os.args()` leaves out the program name. Use `std.os.argv0_bytes()`.
- We compress tiles with Blood's own gzip on purpose. Its bytes and sizes differ a little from zlib's, so Tippecanoe tests that depend on them go in `tests/compat/blood-compression.txt`, where `tests/compat/close/` checks everything else. Do not list a test there for any other reason.

## Before you finish

1. Run `scripts/check.sh`: the guardrails, then `blood check`, `blood lint`, and `blood test`.
2. If you changed what a program outputs, run `scripts/compat.sh --update` and commit the new passes. `tests/compat/passing.txt` only grows.
3. If you changed the guardrails, also run `scripts/guardrails_test.sh`.
4. If you moved a boundary, update `ARCHITECTURE.md` in the same pull request.

In a new clone, run `git config core.hooksPath .githooks` once so the guardrails run before every push.

## Pull requests

- Never credit an AI tool as an author or co-author, or add a "Generated with" line, in commits or pull requests.
- Only `swork1` and the Google Labs Stitch app can open pull requests or create branches.
- GitHub Actions runs the same checks on every pull request. A newer push stops the older run.
- [windows.yml](.github/workflows/windows.yml) runs `scripts/check.sh` on Windows after a merge. Pull requests do not wait for it, so fix `main` if it fails.
- [pull-requests.yml](.github/workflows/pull-requests.yml) squash-merges what passes, oldest first, and deletes the branch. Stitch pull requests wait for an approval from `swork1` on their latest commit; open a draft to hold one back.
- If yours conflicts or fails a check, you get one comment per problem and commit, up to 10 in all. Fix it and push. For a conflict, merge `main` into your branch; do not force-push.

## This repo is public

Pushed history stays public. Keep these out of commits, pull requests, and issues:

- secrets, tokens, and credentials;
- personal details, home folder paths, and machine names;
- session IDs, chat logs, and private notes;
- the names or details of private projects;
- raw logs, benchmark dumps, and build output.

The guardrails catch common cases in files and commits, but not in pull request or issue text. To block more words, list them one per line, each longer than 3 letters, in `.git/info/private-words`, which git never commits.
