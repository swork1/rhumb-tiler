#!/usr/bin/env python3
"""Sequential auto-merge poller for small Fly machines (256MB RAM, stdlib only)."""

from __future__ import annotations

import json
import os
import signal
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

API_BASE = "https://api.github.com"
REPO = os.environ["REPO"]
OWNER, NAME = REPO.split("/", 1)
GITHUB_TOKEN = os.environ["GITHUB_TOKEN"]
PR_COMMENT_TOKEN = os.environ.get("PR_COMMENT_TOKEN") or GITHUB_TOKEN
POLL_INTERVAL = float(os.environ.get("POLL_INTERVAL_SECONDS", "12"))
MAX_MERGEABLE_ATTEMPTS = int(os.environ.get("MAX_MERGEABLE_ATTEMPTS", "5"))
BACKOFF_STEP_SECONDS = float(os.environ.get("BACKOFF_STEP_SECONDS", "2"))

STOP_REQUESTED = False


def log(msg: str) -> None:
    ts = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    print(f"[{ts}] {msg}", flush=True)


def handle_signal(signum: int, _frame: object) -> None:
    global STOP_REQUESTED
    log(f"Received signal {signum}, shutting down...")
    STOP_REQUESTED = True


signal.signal(signal.SIGTERM, handle_signal)
signal.signal(signal.SIGINT, handle_signal)


def api_request(
    method: str,
    url: str,
    payload: dict | None = None,
    token: str = GITHUB_TOKEN,
    timeout: int = 20,
) -> tuple[int, dict, object]:
    body_bytes = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {
        "Authorization": f"Bearer {token}",
        "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28",
        "User-Agent": "fly-auto-merge-poller/1.0",
    }
    if body_bytes is not None:
        headers["Content-Type"] = "application/json"

    last_err: Exception | None = None
    for attempt in range(1, 4):
        req = urllib.request.Request(url, data=body_bytes, headers=headers, method=method)
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                raw = resp.read().decode("utf-8", errors="replace")
                data = json.loads(raw) if raw.strip() else {}
                return resp.status, dict(resp.headers.items()), data
        except urllib.error.HTTPError as exc:
            raw = exc.read().decode("utf-8", errors="replace")
            try:
                data = json.loads(raw) if raw.strip() else {}
            except json.JSONDecodeError:
                data = {"message": raw}
            if exc.code == 429 or exc.code >= 500:
                log(f"API {method} {url} attempt {attempt} got HTTP {exc.code}; retrying...")
                last_err = exc
                time.sleep(attempt * 2)
                continue
            return exc.code, dict(exc.headers.items()), data
        except Exception as exc:
            log(f"API {method} {url} attempt {attempt} failed: {exc}")
            last_err = exc
            if attempt < 3:
                time.sleep(attempt * 2)

    raise RuntimeError(f"API {method} {url} failed after 3 attempts: {last_err}")


def rest_paginate(url: str) -> list:
    items: list = []
    next_url: str | None = url
    while next_url:
        code, headers, data = api_request("GET", next_url)
        if not (200 <= code < 300):
            raise RuntimeError(f"GET {next_url} returned HTTP {code}: {data}")
        if isinstance(data, list):
            items.extend(data)
        else:
            items.append(data)
        next_url = parse_next_link(headers)
    return items


def parse_next_link(headers: dict) -> str | None:
    link = next((v for k, v in headers.items() if k.lower() == "link"), None)
    if not link:
        return None
    for part in link.split(","):
        if 'rel="next"' in part:
            start = part.find("<")
            end = part.find(">", start + 1)
            if start != -1 and end != -1:
                return part[start + 1 : end]
    return None


GQL_QUERY = """
query($owner: String!, $name: String!, $after: String) {
  repository(owner: $owner, name: $name) {
    pullRequests(states: OPEN, baseRefName: "main", first: 100, after: $after, orderBy: {field: CREATED_AT, direction: ASC}) {
      pageInfo { hasNextPage endCursor }
      nodes {
        number
        isDraft
        baseRefName
        headRefName
        headRefOid
        mergeable
        mergeStateStatus
        headRepository { nameWithOwner }
        commits(last: 1) {
          nodes {
            commit {
              statusCheckRollup {
                contexts(first: 100) {
                  pageInfo { hasNextPage }
                  nodes {
                    __typename
                    ... on CheckRun { name status conclusion detailsUrl }
                    ... on StatusContext { context state }
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
"""


def fetch_open_prs() -> list[dict]:
    nodes: list[dict] = []
    after: str | None = None
    while True:
        code, _hdrs, data = api_request(
            "POST",
            f"{API_BASE}/graphql",
            {"query": GQL_QUERY, "variables": {"owner": OWNER, "name": NAME, "after": after}},
        )
        if not (200 <= code < 300) or not isinstance(data, dict) or data.get("errors"):
            raise RuntimeError(f"GraphQL failed (HTTP {code}): {data}")
        prs = data["data"]["repository"]["pullRequests"]
        nodes.extend(prs.get("nodes") or [])
        page_info = prs.get("pageInfo") or {}
        if not page_info.get("hasNextPage") or not page_info.get("endCursor"):
            break
        after = page_info["endCursor"]

    eligible = [
        pr
        for pr in nodes
        if not pr.get("isDraft")
        and pr.get("baseRefName") == "main"
        and ((pr.get("headRepository") or {}).get("nameWithOwner") or "") == REPO
    ]
    eligible.sort(key=lambda pr: pr["number"])
    return eligible


def check_blocking_from_gql(pr_row: dict) -> tuple[list[str], list[str]]:
    commits = ((pr_row.get("commits") or {}).get("nodes") or [])
    rollup = ((commits[0].get("commit") or {}).get("statusCheckRollup") if commits else None) or {}
    contexts = (rollup.get("contexts") or {}).get("nodes") or []

    blocking_checks: list[str] = []
    blocking_statuses: list[str] = []

    for ctx in contexts:
        kind = ctx.get("__typename")
        if kind == "CheckRun":
            name = ctx.get("name") or ""
            if name == "auto-merge":
                continue
            status = (ctx.get("status") or "").lower()
            conclusion = (ctx.get("conclusion") or "").lower()
            if status != "completed" or conclusion not in ("success", "neutral", "skipped"):
                blocking_checks.append(f"{name} (status={status}, conclusion={conclusion or 'null'})")
        elif kind == "StatusContext":
            context = ctx.get("context") or ""
            state = (ctx.get("state") or "").lower()
            if state != "success":
                blocking_statuses.append(f"{context} (state={state})")

    return blocking_checks, blocking_statuses


def check_blocking_from_rest(sha: str) -> tuple[list[str], list[str]]:
    check_runs_pages = rest_paginate(f"{API_BASE}/repos/{REPO}/commits/{sha}/check-runs?per_page=100")
    blocking_checks: list[str] = []
    for page in check_runs_pages:
        for cr in page.get("check_runs") or []:
            name = cr.get("name") or ""
            if name == "auto-merge":
                continue
            status = (cr.get("status") or "").lower()
            conclusion = (cr.get("conclusion") or "").lower()
            if status != "completed" or conclusion not in ("success", "neutral", "skipped"):
                blocking_checks.append(f"{name} (status={status}, conclusion={conclusion or 'null'})")

    statuses_pages = rest_paginate(f"{API_BASE}/repos/{REPO}/commits/{sha}/status?per_page=100")
    blocking_statuses: list[str] = []
    for page in statuses_pages:
        for st in page.get("statuses") or []:
            context = st.get("context") or ""
            state = (st.get("state") or "").lower()
            if state != "success":
                blocking_statuses.append(f"{context} (state={state})")

    return blocking_checks, blocking_statuses


def handle_conflict_comment(pr_num: int, head_sha: str, earlier_open_pr: int | None) -> int:
    if earlier_open_pr is not None:
        log(f"PR #{pr_num}: deferring conflict comment while earlier PR #{earlier_open_pr} is still open.")
        return earlier_open_pr

    if not head_sha:
        log(f"PR #{pr_num}: missing head SHA; skipping conflict comment.")
        return pr_num

    marker = f"<!-- auto-merge-conflict:{head_sha} -->"
    try:
        comments = rest_paginate(f"{API_BASE}/repos/{REPO}/issues/{pr_num}/comments?per_page=100")
    except Exception as exc:
        log(f"PR #{pr_num}: failed to fetch comments: {exc}")
        return pr_num

    if any(marker in (c.get("body") or "") for c in comments):
        log(f"PR #{pr_num}: conflict comment already posted for {head_sha[:7]}; skipping.")
        return pr_num

    body = (
        f"Stitch, please resolve the merge conflicts with `main` at commit `{head_sha[:7]}` "
        f"so this PR can be auto-merged.\n\n{marker}"
    )
    code, _hdrs, data = api_request(
        "POST",
        f"{API_BASE}/repos/{REPO}/issues/{pr_num}/comments",
        {"body": body},
        token=PR_COMMENT_TOKEN,
    )
    if 200 <= code < 300:
        log(f"PR #{pr_num}: posted merge-conflict comment for {head_sha[:7]}.")
    else:
        log(f"PR #{pr_num}: failed to post conflict comment (HTTP {code}): {data}")
    return pr_num


def process_once() -> None:
    prs = fetch_open_prs()
    if not prs:
        return

    earlier_open_pr: int | None = None
    merged_any = False

    for pr_row in prs:
        if STOP_REQUESTED:
            return

        pr_num = pr_row["number"]
        head_ref = pr_row.get("headRefName") or ""
        head_sha = pr_row.get("headRefOid") or ""
        gql_mergeable = pr_row.get("mergeable") or "UNKNOWN"
        gql_state = (pr_row.get("mergeStateStatus") or "UNKNOWN").lower()

        commits = ((pr_row.get("commits") or {}).get("nodes") or [])
        rollup = ((commits[0].get("commit") or {}).get("statusCheckRollup") if commits else None) or {}
        has_more_contexts = bool(((rollup.get("contexts") or {}).get("pageInfo") or {}).get("hasNextPage"))

        mergeable_map = {"MERGEABLE": "true", "CONFLICTING": "false"}
        mergeable = mergeable_map.get(gql_mergeable, "null")
        mergeable_state = gql_state
        need_rest_checks = has_more_contexts

        if merged_any or mergeable == "null" or mergeable_state in ("unknown", ""):
            fetch_ok = False
            pr_data: dict = {}
            for attempt in range(1, MAX_MERGEABLE_ATTEMPTS + 1):
                code, _hdrs, raw = api_request("GET", f"{API_BASE}/repos/{REPO}/pulls/{pr_num}")
                if not (200 <= code < 300) or not isinstance(raw, dict):
                    log(f"PR #{pr_num}: failed to fetch details (HTTP {code}); skipping.")
                    fetch_ok = False
                    break
                pr_data = raw
                fetch_ok = True
                m_val = pr_data.get("mergeable")
                mergeable = "null" if m_val is None else ("true" if m_val else "false")
                mergeable_state = (pr_data.get("mergeable_state") or "").lower()
                if mergeable != "null" and mergeable_state not in ("unknown", ""):
                    break
                if attempt < MAX_MERGEABLE_ATTEMPTS:
                    wait_s = attempt * BACKOFF_STEP_SECONDS
                    log(f"PR #{pr_num}: mergeability pending ({mergeable}/{mergeable_state}); retry in {wait_s:.0f}s")
                    time.sleep(wait_s)

            if not fetch_ok:
                earlier_open_pr = earlier_open_pr or pr_num
                continue

            if (
                pr_data.get("state") != "open"
                or pr_data.get("draft") is not False
                or (pr_data.get("base") or {}).get("ref") != "main"
                or ((pr_data.get("head") or {}).get("repo") or {}).get("full_name") != REPO
            ):
                continue

            new_sha = (pr_data.get("head") or {}).get("sha") or ""
            head_ref = (pr_data.get("head") or {}).get("ref") or head_ref
            if new_sha and new_sha != head_sha:
                head_sha = new_sha
                need_rest_checks = True

        if mergeable_state == "dirty":
            log(f"PR #{pr_num}: merge conflicts with main on {head_sha[:7]} ({mergeable}/{mergeable_state}).")
            earlier_open_pr = handle_conflict_comment(pr_num, head_sha, earlier_open_pr)
            continue

        if mergeable != "true" or mergeable_state not in ("clean", "has_hooks", "unstable"):
            log(f"PR #{pr_num}: not merge-ready ({mergeable}/{mergeable_state}).")
            earlier_open_pr = earlier_open_pr or pr_num
            continue

        if need_rest_checks:
            blocking_checks, blocking_statuses = check_blocking_from_rest(head_sha)
        else:
            blocking_checks, blocking_statuses = check_blocking_from_gql(pr_row)

        if blocking_checks:
            log(f"PR #{pr_num}: blocking check runs on {head_sha[:7]}: {', '.join(blocking_checks)}.")
            earlier_open_pr = earlier_open_pr or pr_num
            continue

        if blocking_statuses:
            log(f"PR #{pr_num}: blocking commit statuses on {head_sha[:7]}: {', '.join(blocking_statuses)}.")
            earlier_open_pr = earlier_open_pr or pr_num
            continue

        log(f"PR #{pr_num}: green and clean on {head_sha[:7]}; squash-merging...")
        code, _hdrs, data = api_request(
            "PUT",
            f"{API_BASE}/repos/{REPO}/pulls/{pr_num}/merge",
            {"merge_method": "squash", "sha": head_sha},
        )
        if code != 200:
            msg = data.get("message", "") if isinstance(data, dict) else str(data)
            log(f"PR #{pr_num}: failed to merge (HTTP {code}: {msg}).")
            earlier_open_pr = earlier_open_pr or pr_num
            continue

        merged_any = True
        log(f"PR #{pr_num}: merged.")

        if head_ref:
            encoded_ref = "/".join(urllib.parse.quote(seg, safe="") for seg in head_ref.split("/"))
            del_code, _hdrs, _data = api_request("DELETE", f"{API_BASE}/repos/{REPO}/git/refs/heads/{encoded_ref}")
            if del_code not in (204, 404, 422):
                log(f"PR #{pr_num}: branch delete returned HTTP {del_code}.")


def main() -> int:
    log(f"Starting auto-merge poller for {REPO} (interval={POLL_INTERVAL}s)")
    try:
        while not STOP_REQUESTED:
            try:
                process_once()
            except Exception as exc:
                log(f"Poll cycle error: {exc}")

            sleep_left = POLL_INTERVAL
            while sleep_left > 0 and not STOP_REQUESTED:
                step = min(1.0, sleep_left)
                time.sleep(step)
                sleep_left -= step
    finally:
        log("Poller stopped.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
