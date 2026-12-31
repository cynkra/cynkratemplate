#!/usr/bin/env bash

# Posts a comment that links to a run with changes to apply.
#
# A fork controls the run, so nothing it produced goes into the comment or the log:
# the artifact is only asked for, never downloaded.
# The summary of the run says how to apply the changes.

set -euo pipefail

: "${REPO:?}" "${RUN_ID:?}" "${CONCLUSION:?}" "${HEAD_SHA:?}" "${PR_NUMBER:?}"
RUN_ATTEMPT=${RUN_ATTEMPT-}
RUN_STARTED_AT=${RUN_STARTED_AT-}
ARTIFACT=${ARTIFACT:-format-diff}
FINDING=${FINDING:-The formatting check found something to fix}

check() { # <name> <regex>
  [[ "${!1}" =~ $2 ]] || { echo "$1 is not valid." >&2; exit 1; }
}
check RUN_ID '^[0-9]+$'
check RUN_ATTEMPT '^[0-9]*$'
check RUN_STARTED_AT '^([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z)?$'
check PR_NUMBER '^[0-9]+$'
check HEAD_SHA '^[0-9a-f]{40,64}$'
check ARTIFACT '^[A-Za-z0-9._-]+$'

if [ "${CONCLUSION}" = success ]; then
  echo "The run succeeded. Nothing to do."
  exit 0
fi

# The list covers all attempts of the run, so those of earlier ones are left out.
# Timestamps of this one form compare as strings.
count=$(
  gh api "repos/${REPO}/actions/runs/${RUN_ID}/artifacts?name=${ARTIFACT}&per_page=100" |
    jq --arg since "${RUN_STARTED_AT}" \
      '[.artifacts[] | select((.expired | not) and ($since == "" or .created_at >= $since))] | length'
)
if [ "${count}" -eq 0 ]; then
  echo "The run has no changes to apply. Nothing to do."
  exit 0
fi

url="${GITHUB_SERVER_URL:-https://github.com}/${REPO}/actions/runs/${RUN_ID}${RUN_ATTEMPT:+/attempts/${RUN_ATTEMPT}}"

gh api --silent -X POST "repos/${REPO}/issues/${PR_NUMBER}/comments" \
  -f "body=${FINDING} in ${HEAD_SHA}. [The summary of the run](${url}) says how to apply it."
echo "Posted a comment."
