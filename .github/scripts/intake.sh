#!/usr/bin/env bash
# The intake workflow's logic. No AI: people draft issues through Kai in Cliq, agents file them with the
# issue-intake skill, and this script only labels the source, enforces the agent cap and lints the structure.
# usage: intake.sh decide | lint
set -euo pipefail

R="$GITHUB_REPOSITORY"
CAP="${AGENT_DAILY_CAP:-5}"
LMARK='<!-- issue-lint -->'
mkdir -p intake

enc()    { jq -rn --arg s "$1" '$s|@uri'; }
add()    { gh api -X POST "repos/$R/issues/$N/labels" -f "labels[]=$1" >/dev/null; }
del()    { gh api -X DELETE "repos/$R/issues/$N/labels/$(enc "$1")" >/dev/null 2>&1 || true; }
say()    { gh api -X POST "repos/$R/issues/$N/comments" -F "body=@$1" >/dev/null; }
out()    { echo "$1=$2" >> "${GITHUB_OUTPUT:-/dev/null}"; }
labels() { gh api "repos/$R/issues/$N" --jq '[.labels[].name] | join(",")'; }
has()    { [[ ",$1," == *",$2,"* ]]; }
url()    { echo "https://github.com/$R/issues/$N"; }

notify() { # $1 = text; Zoho Cliq channel incoming webhook, optional
  [[ -n "${CLIQ_WEBHOOK_URL:-}" ]] || return 0
  curl -fsS -X POST -H 'Content-Type: application/json' \
    -d "$(jq -n --arg t "$1" '{text: $t}')" "$CLIQ_WEBHOOK_URL" >/dev/null || echo "cliq notify failed"
}

agent_source() { # AGENT_LOGINS="anglerfox-support[bot]=support,anglerfox-marketing[bot]=marketing,anglerfox-dev[bot]=dev-agent"
  local pair
  IFS=',' read -ra pairs <<<"${AGENT_LOGINS:-}"
  for pair in "${pairs[@]}"; do
    [[ "${pair%%=*}" == "$SENDER" ]] && { echo "${pair#*=}"; return; }
  done
  [[ "$SENDER_TYPE" == "Bot" ]] && echo "agent" || true
}
trusted_human() { # a person with at least Triage access to this repo
  [[ "$SENDER_TYPE" == "User" ]] || return 1
  [[ "$ASSOC" =~ ^(OWNER|MEMBER|COLLABORATOR)$ ]] && return 0
  # The event's author_association says CONTRIBUTOR for members whose org membership is private, so ask for the access level.
  local p
  p=$(gh api "repos/$R/collaborators/$(enc "$SENDER")/permission" --jq .permission 2>/dev/null || true)
  [[ "$p" =~ ^(admin|maintain|write|triage)$ ]]
}

decide() {
  local src lint=false
  src=$(agent_source)
  if [[ "$ACTION" == "opened" ]]; then
    if [[ -z "$src" ]]; then trusted_human && src=human || src=external; fi
    for l in ${LABELS//,/ }; do [[ "$l" == source:* && "$l" != "source:$src" ]] && del "$l"; done
    add "source:$src"
    if [[ "$src" == "external" ]]; then
      printf 'Opened by someone outside the team, so no agent will act on it until a TL reviews it.\n' > intake/c.md
      say intake/c.md; add needs:tl; notify "Outside issue held for a TL: $(url)"
      out lint false; return
    fi
    if [[ "$SENDER_TYPE" == "Bot" ]]; then
      local today count
      today=$(date -u +%F)
      count=$(gh api --paginate "repos/$R/issues?creator=$(enc "$SENDER")&state=all&since=${today}T00:00:00Z&per_page=100" \
        --jq "[.[] | select(.pull_request | not) | select(.created_at >= \"${today}T00:00:00Z\")] | length" | awk '{s+=$1} END {print s+0}')
      if (( count > CAP )); then
        printf 'This agent has filed %s issues today, above the cap of %s. Held for a TL; it will not be triaged until a TL removes `needs:tl`.\n' "$count" "$CAP" > intake/c.md
        say intake/c.md; add needs:tl; notify "Agent $SENDER is over its daily issue cap: $(url)"
        out lint false; return
      fi
    fi
    lint=true
  elif [[ -n "$src" ]] || trusted_human; then   # edited or reopened by the team or a registered agent
    lint=true
  fi
  echo "source=${src:-?} lint=$lint"
  out lint "$lint"
}

lint() {
  local now result id text
  now=$(labels)
  gh api "repos/$R/issues/$N" --jq '"# " + .title + "\n\n" + (.body // "")' > intake/lint-issue.md
  python3 .github/scripts/issue_lint.py intake/lint-issue.md "$now" .github/ISSUE_TEMPLATE > intake/lint.md
  result=$(head -n1 intake/lint.md | awk '{print $2}')
  [[ "$result" == "skipped" ]] && { echo "lint skipped"; return; }
  if [[ "$result" == "pass" ]]; then
    text=$'## Structure lint: PASS\n\nReady for triage.\n\n<details><summary>Checks</summary>\n\n'"$(tail -n +2 intake/lint.md)"$'\n\n</details>'
  else
    text="## Structure lint: FAIL"$'\n\n'"@$AUTHOR, fix the rows marked FAIL by editing the issue body; lint runs again on every edit."$'\n\n'"$(tail -n +2 intake/lint.md | grep -E '^\| (Check|---)|FAIL|WARN')"
  fi
  printf '%s\n%s\n' "$LMARK" "$text" > intake/c.md
  id=$(gh api --paginate "repos/$R/issues/$N/comments?per_page=100" --jq ".[] | select(.body | startswith(\"$LMARK\")) | .id" | tail -n1)
  if [[ -n "$id" ]]; then gh api -X PATCH "repos/$R/issues/comments/$id" -F "body=@intake/c.md" >/dev/null; else say intake/c.md; fi
  if [[ "$result" == "pass" ]]; then
    del needs:fix
    if has "$now" state:intake; then del state:intake; add state:triage; fi
  else
    add needs:fix; del state:triage; add state:intake
    has "$now" source:human && notify "Lint failed on $(url)"
  fi
  echo "lint: $result"
}

case "${1:-}" in
  decide|lint) "$1" ;;
  *) echo "usage: intake.sh decide|lint" >&2; exit 2 ;;
esac
