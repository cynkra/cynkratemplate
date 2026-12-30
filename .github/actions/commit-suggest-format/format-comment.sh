#!/usr/bin/env bash

# Keeps the formatting comment of a pull request in step with its latest `format-suggest` run.
#
# The artifact comes from a run that a fork controls, so it is read as data:
# - Only the entry `format.diff` is read, as a stream of limited length.
#   Nothing is unpacked, so no path or symbolic link in the archive reaches the disk.
# - Nothing from it, not even a file name, is printed to the log,
#   where a line could be taken for a workflow command.
# - The comment shows it only inside a fence it cannot close.
#   Where it is too long, or holds characters a reader would not see, the comment links to the run instead.

set -euo pipefail

: "${REPO:?}" "${RUN_ID:?}" "${CONCLUSION:?}" "${HEAD_SHA:?}" "${PR_NUMBER:?}"

# The first line of the comment.
# The comment for the patch of `rcc` starts differently, whatever that patch contains.
tag='<!-- format-suggest -->'

# GitHub allows 65,536 characters in a comment; this leaves room for the text around the diff.
max_bytes=60000
# Larger archives are not downloaded, and no more than this is read from smaller ones.
max_read_bytes=10000000

# The ids of the comments this script has posted
find_comments() {
  gh api --paginate "repos/${REPO}/issues/${PR_NUMBER}/comments?per_page=100" \
    --jq ".[] | select(.user.login == \"github-actions[bot]\" and (.body | startswith(\"${tag}\"))) | .id"
}

case "${CONCLUSION}" in
  success)
    ids=$(find_comments)
    for id in ${ids}; do
      gh api --silent -X DELETE "repos/${REPO}/issues/comments/${id}"
      echo "The formatting is right, deleted comment ${id}."
    done
    exit 0
    ;;
  failure) ;;
  *)
    echo "The run was neither a success nor a failure, nothing to do."
    exit 0
    ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf "${tmp}"' EXIT
diff="${tmp}/format.diff"
body="${tmp}/body.md"

# A run that was started again can have several artifacts of this name: take the newest.
artifact=$(
  gh api "repos/${REPO}/actions/runs/${RUN_ID}/artifacts?name=format-diff&per_page=100" \
    --jq '[.artifacts[] | select(.expired | not)] | max_by(.id) // empty | "\(.id) \(.size_in_bytes)"'
)
if [ -z "${artifact}" ]; then
  echo "The run failed without a diff, so for another reason than the formatting. Nothing to do."
  exit 0
fi
read -r artifact_id zip_bytes <<<"${artifact}"

show=true
if [ "${zip_bytes}" -gt "${max_read_bytes}" ]; then
  show=false
  : >"${diff}"
else
  gh api "repos/${REPO}/actions/artifacts/${artifact_id}/zip" >"${tmp}/artifact.zip"
  # `unzip` fails for a missing entry and a broken archive, which leaves the diff empty,
  # and when `head` has read enough.
  { unzip -p "${tmp}/artifact.zip" format.diff </dev/null 2>/dev/null || true; } |
    head -c "${max_read_bytes}" >"${diff}"
  if [ ! -s "${diff}" ]; then
    echo "The artifact holds no diff. Nothing to do."
    exit 0
  fi
fi

# The fence has to be longer than any run of backticks in the diff.
# It stands in the comment twice, so it counts toward the size.
longest=$({ LC_ALL=C grep -ao '`\+' "${diff}" || true; } | awk '{ if (length($0) > n) n = length($0) } END { print n + 0 }')
fence_bytes=$((longest > 2 ? longest + 1 : 3))

if [ "$(($(wc -c <"${diff}") + 2 * fence_bytes))" -gt "${max_bytes}" ]; then
  show=false
elif ! iconv -f UTF-8 -t UTF-8 "${diff}" >/dev/null 2>&1; then
  show=false
# Control, invisible, bidirectional and private-use characters, apart from tabs
elif LC_ALL=C.UTF-8 grep -qaP '[^\P{Cc}\t]|[\p{Cf}\p{Co}]' "${diff}"; then
  show=false
# The comment for `rcc` is found by this text anywhere in a comment, and would replace this one.
elif grep -qaF 'thollander/actions-comment-pull-request' "${diff}"; then
  show=false
fi

# Whether the diff changes a file with one of these extensions.
# git ends a name that contains a space with a tab, and quotes unusual ones.
changes() { # <extensions>
  grep -qaE "^\+\+\+ \"?b/.*\.($1)\"?"$'\t'"?\$" "${diff}"
}

run_url="https://github.com/${REPO}/actions/runs/${RUN_ID}"

# shellcheck disable=SC2016 # the backticks are Markdown
{
  echo "${tag}"
  echo '## Formatting needed'
  echo
  echo "The \`format-suggest\` check found formatting to fix in ${HEAD_SHA}."
  if [ "${show}" = true ]; then
    echo 'Save the diff below to a file and run `git apply` on it.'
  else
    echo "The diff is too long for a comment, or holds characters that a comment would not show correctly."
    echo "Download the \`format-diff\` artifact of [the run](${run_url}), and run \`git apply\` on the \`format.diff\` in it."
  fi
  if changes '[rR]'; then
    echo 'For R sources, you can also run `air format .`.'
  fi
  if changes 'c|cc|cpp|h|hpp'; then
    echo 'For C and C++ sources, you can also run `clang-format -i` (version 21) on the files in the diff.'
  fi
  echo 'If the diff lists files you did not touch, update your branch from the base branch first, and apply what is left.'
  echo
  if [ "${show}" = true ]; then
    fence=$(printf '`%.0s' $(seq "${fence_bytes}"))
    echo '<details>'
    echo '<summary>Show the diff</summary>'
    echo
    echo "${fence}diff"
    cat "${diff}"
    # An artifact made by hand may lack the last newline.
    [ -z "$(tail -c 1 "${diff}")" ] || echo
    echo "${fence}"
    echo
    echo '</details>'
    echo
  fi
  echo 'This comment is deleted once the check succeeds.'
} >"${body}"

ids=$(find_comments)
id=${ids%%$'\n'*}
if [ -n "${id}" ]; then
  gh api --silent -X PATCH "repos/${REPO}/issues/comments/${id}" -F "body=@${body}"
  echo "Updated comment ${id}."
else
  gh api --silent -X POST "repos/${REPO}/issues/${PR_NUMBER}/comments" -F "body=@${body}"
  echo "Posted a comment."
fi
