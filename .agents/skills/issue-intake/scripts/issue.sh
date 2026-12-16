#!/usr/bin/env bash
# REST-only GitHub wrapper for filing and updating task issues (gh issue/pr use GraphQL, which some sandboxes block).
# Set ISSUE_REPO=owner/repo to override detection from the git remote.
set -euo pipefail

repo() {
  if [[ -n "${ISSUE_REPO:-}" ]]; then echo "$ISSUE_REPO"; return; fi
  git remote get-url origin | sed -E 's#(\.git)?/?$##; s#.*[:/]([^/]+)/([^/]+)$#\1/\2#'
}
usage() { echo "usage: issue.sh repo | list | search WORDS | get N | create TYPE TITLE FILE | update N FILE | comment N FILE" >&2; exit 2; }
TYPES="bug feature ops content customization"

cmd="${1:-}"; [[ -n "$cmd" ]] || usage
R=$(repo)
mkdir -p .issue-drafts

case "$cmd" in
  repo) echo "$R" ;;
  list)
    gh api --paginate "repos/$R/issues?state=all&per_page=100" \
      --jq '.[] | select(.pull_request | not) | [.number, .state, .title, ([.labels[].name] | join(","))] | @tsv' ;;
  search)
    shift; q="$*"; [[ -n "$q" ]] || usage
    gh api -X GET search/issues -f q="repo:$R is:issue $q" -f per_page=10 \
      --jq '.items[] | [.number, .state, .title] | @tsv' ;;
  get)
    gh api "repos/$R/issues/$2" --jq '{number, title, state, labels: [.labels[].name], body}' ;;
  create)
    [[ $# -eq 4 ]] || usage
    t="$2"; [[ " $TYPES " == *" $t "* ]] || { echo "TYPE must be one of: $TYPES" >&2; exit 2; }
    [[ -s "$4" ]] || { echo "body file $4 is empty" >&2; exit 2; }
    gh api -X POST "repos/$R/issues" -f "title=$3" -F "body=@$4" \
      -f "labels[]=type:$t" -f 'labels[]=state:intake' --jq '.html_url' ;;
  update)
    gh api -X PATCH "repos/$R/issues/$2" -F "body=@$3" --jq '.html_url' ;;
  comment)
    gh api -X POST "repos/$R/issues/$2/comments" -F "body=@$3" --jq '.html_url' ;;
  *) usage ;;
esac
