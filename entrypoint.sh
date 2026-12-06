#!/usr/bin/env bash
# Reads an issue_comment event and replies to a configured slash command.
# All inputs arrive through env vars and the event file, never through ${{ }}.
set -euo pipefail

event="${GITHUB_EVENT_PATH:?GITHUB_EVENT_PATH is not set}"
repo="${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is not set}"
commands="${INPUT_COMMANDS:-}"
allowed="${INPUT_ALLOWED_ASSOCIATIONS:-OWNER,MEMBER,COLLABORATOR}"
out="${GITHUB_OUTPUT:-/dev/null}"

comment_id=$(jq -r '.comment.id // empty' "$event")
issue_number=$(jq -r '.issue.number // empty' "$event")
body=$(jq -r '.comment.body // ""' "$event")
author=$(jq -r '.comment.user.login // ""' "$event")
user_type=$(jq -r '.comment.user.type // ""' "$event")
association=$(jq -r '.comment.author_association // ""' "$event")

if [[ -z "$comment_id" || -z "$issue_number" ]]; then
  echo "::error::This action only runs on issue_comment events"
  exit 1
fi

if [[ "$user_type" == "Bot" ]]; then
  echo "Comment is from a bot, ignoring"
  exit 0
fi

# The command is the first word of the comment.
read -r cmd _ <<<"$body" || true
if [[ "$cmd" != /* ]]; then
  echo "Comment is not a command, ignoring"
  exit 0
fi

react() {
  gh api --silent -X POST "repos/$repo/issues/comments/$comment_id/reactions" \
    -f content="$1" || echo "::warning::Could not add $1 reaction"
}

fail() {
  react -1
  echo "::error::$1"
  exit 1
}

react eyes

if [[ ",${allowed// /}," != *",$association,"* ]]; then
  fail "$author ($association) is not allowed to run commands (allowed: $allowed)"
fi

reply=""
found=false
while IFS= read -r line; do
  read -r name rest <<<"$line" || true
  if [[ -n "$name" && "$name" == "$cmd" ]]; then
    reply="$rest"
    found=true
    break
  fi
done <<<"$commands"

if [[ "$found" != true ]]; then
  fail "Unknown command: $cmd"
fi

if ! gh api --silent -X POST "repos/$repo/issues/$issue_number/comments" -f body="$reply"; then
  fail "Could not post reply for $cmd"
fi

react +1
echo "command=$cmd" >>"$out"
echo "Replied to $cmd from $author"
