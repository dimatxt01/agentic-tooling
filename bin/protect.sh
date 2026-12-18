#!/usr/bin/env bash
# agentic protect <repo-path | owner/name> [--branch B] [--check NAME] [--solo] [--apply]
# Prints the GitHub branch protection for the default branch: require a PR, the named CI job (pinned to
# GitHub Actions), code-owner review, an up-to-date branch, resolved conversations, and admins included.
# It only prints. With --apply it runs the same call through gh.
# --solo drops the review requirement (a lone owner cannot approve their own PR); use it only when a merge does not deploy.
set -euo pipefail
target=""; branch=""; check="check"; solo=0; apply=0
while [ $# -gt 0 ]; do
  case "$1" in
    --branch) branch="$2"; shift 2 ;;
    --check)  check="$2"; shift 2 ;;
    --solo)   solo=1; shift ;;
    --apply)  apply=1; shift ;;
    *) target="$1"; shift ;;
  esac
done
[ -n "$target" ] || { echo "usage: agentic protect <repo-path | owner/name> [--branch B] [--check NAME] [--solo] [--apply]" >&2; exit 2; }

if [ -d "$target" ]; then
  url="$(git -C "$target" remote get-url origin 2>/dev/null)" || { echo "no origin remote in $target" >&2; exit 2; }
  slug="$(printf '%s' "$url" | sed -E 's#^(git@[^:]+:|https?://[^/]+/)##; s#\.git$##')"
  [ -n "$branch" ] || branch="$(git -C "$target" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')"
else
  slug="$target"
fi
[[ "$slug" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "not a GitHub owner/name: $slug" >&2; exit 2; }
[ -n "$branch" ] || branch=main

body="$(node -e '
const [check, solo] = [process.argv[1], process.argv[2] === "1"];
console.log(JSON.stringify({
  required_status_checks: { strict: true, checks: [{ context: check, app_id: 15368 }] },
  enforce_admins: true,
  required_pull_request_reviews: solo ? { required_approving_review_count: 0 }
    : { required_approving_review_count: 1, require_code_owner_reviews: true, dismiss_stale_reviews: true },
  required_conversation_resolution: true,
  restrictions: null,
}, null, 2))' "$check" "$solo")"

endpoint="repos/$slug/branches/$branch/protection"
if [ "$apply" = 1 ]; then
  printf '%s\n' "$body" | gh api -X PUT "$endpoint" --input - >/dev/null
  echo "applied branch protection to $slug@$branch (required check: $check)"
else
  echo "# Branch protection for $slug@$branch. Nothing has been changed. Rerun with --apply to run it."
  echo "# The PUT replaces the branch's whole existing protection, including any other required checks."
  echo "# Check the current one first: gh api $endpoint"
  echo "gh api -X PUT $endpoint --input - <<'JSON'"
  printf '%s\n' "$body"
  echo "JSON"
fi
