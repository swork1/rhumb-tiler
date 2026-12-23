# Auto-merge poller

One small Fly machine runs `poller.py`. Every 30 seconds it squash-merges open, non-draft pull requests to `main` that have no conflicts and no failing checks. `main` also requires the `guardrails` check to pass. It ignores pull requests from forks.

It needs one Fly secret, `GITHUB_TOKEN`: a fine-grained token for this repository only, with read and write access to **Contents**, **Pull requests**, and **Issues**. It needs nothing else.

```sh
cd ops/auto-merge
fly secrets import --stage   # paste GITHUB_TOKEN=..., then end the input
fly deploy --ha=false --remote-only
```

The token expires. When it does, merges stop and `fly logs` shows HTTP 401 errors. Create a new token, then run the same commands again.
