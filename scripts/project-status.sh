#!/usr/bin/env bash
# Update the GitHub Project status of one port task.
#
# Usage: scripts/project-status.sh <task-id> <todo|in-progress|done> [note]
#   task-id  e.g. T1.4 (matches the "[T1.4] ..." issue title)
#   note     optional text, e.g. a commit SHA; posted as an issue comment
#
# todo         -> Status Todo, issue reopened if closed
# in-progress  -> Status In Progress, issue reopened if closed
# done         -> Status Done, issue closed as completed (work lives on the
#                 feature branch, so "Closes #n" keywords would not fire until
#                 the merge to main)
#
# Requires: gh authenticated with the "project" and "repo" scopes, jq.
set -euo pipefail

OWNER="mantavyam"
PROJECT_NUMBER="15"
PROJECT_ID="PVT_kwHOCMKVk84BuXA3"
STATUS_FIELD_ID="PVTSSF_lAHOCMKVk84BuXA3zhsb5yE"
REPO="deveshmishra09/blink"

usage() {
  echo "usage: $0 <task-id> <todo|in-progress|done> [note]" >&2
  exit 2
}

[[ $# -ge 2 ]] || usage
task_id="$1"
status="$2"
note="${3:-}"

case "$status" in
  todo) option_name="Todo" ;;
  in-progress) option_name="In Progress" ;;
  done) option_name="Done" ;;
  *) usage ;;
esac

option_id=$(gh project field-list "$PROJECT_NUMBER" --owner "$OWNER" --format json \
  --jq ".fields[] | select(.id == \"$STATUS_FIELD_ID\") | .options[] | select(.name == \"$option_name\") | .id")
if [[ -z "$option_id" ]]; then
  echo "error: status option '$option_name' not found in project $PROJECT_NUMBER" >&2
  exit 1
fi

item_json=$(gh project item-list "$PROJECT_NUMBER" --owner "$OWNER" --limit 500 --format json \
  --jq "[.items[] | select(.content.title | startswith(\"[$task_id] \"))] | first")
if [[ -z "$item_json" || "$item_json" == "null" ]]; then
  echo "error: no project item titled '[$task_id] ...'" >&2
  exit 1
fi
item_id=$(jq -r '.id' <<<"$item_json")
issue_number=$(jq -r '.content.number' <<<"$item_json")

issue_state=$(gh issue view "$issue_number" -R "$REPO" --json state --jq .state)
if [[ "$status" == "done" ]]; then
  if [[ "$issue_state" == "OPEN" ]]; then
    gh issue close "$issue_number" -R "$REPO" --reason completed \
      --comment "Done on the feature branch.${note:+ $note}" >/dev/null
  fi
else
  if [[ "$issue_state" == "CLOSED" ]]; then
    gh issue reopen "$issue_number" -R "$REPO" >/dev/null
  fi
  if [[ -n "$note" ]]; then
    gh issue comment "$issue_number" -R "$REPO" --body "$option_name: $note" >/dev/null
  fi
fi

# Set the status last: the project's built-in workflow closes an issue as
# soon as its status becomes Done, so the comment and close above go first.
gh project item-edit --id "$item_id" --project-id "$PROJECT_ID" \
  --field-id "$STATUS_FIELD_ID" --single-select-option-id "$option_id" >/dev/null

echo "$task_id (#$issue_number) -> $option_name"
