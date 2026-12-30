#!/usr/bin/env bash

# Keeps the formatting comment of a pull request in step with its latest `format-suggest` run.
#
# The artifact comes from a run that a fork controls, so it is read as data:
# - Only the entry `format.diff` is read, as a stream of limited length.
#   Nothing is unpacked, so no path or symbolic link in the archive reaches the disk.
# - Nothing from it, not even a file name, is printed to the log,
#   where a line could be taken for a workflow command.
# - The comment shows it only inside a fence it cannot close.
#   Where it is too long, or holds characters that a comment does not show, the comment says so instead.

set -euo pipefail

: "${REPO:?}" "${RUN_ID:?}" "${CONCLUSION:?}" "${HEAD_SHA:?}" "${PR_NUMBER:?}"
[[ "${HEAD_SHA}" =~ ^[0-9a-f]{40,64}$ ]] || { echo "HEAD_SHA is not a commit." >&2; exit 1; }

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

delete_comments() { # <id>...
  local id
  for id; do
    gh api --silent -X DELETE "repos/${REPO}/issues/comments/${id}"
    echo "Deleted comment ${id}."
  done
}

if [ "${CONCLUSION}" = success ]; then
  ids=$(find_comments)
  # shellcheck disable=SC2086 # one word per id
  delete_comments ${ids}
  exit 0
fi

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

# Why the diff is not shown, empty where it is
hidden=''
if [ "${zip_bytes}" -gt "${max_read_bytes}" ]; then
  hidden='The diff is too long for a comment.'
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
longest=$({ LC_ALL=C grep -ao '`\+' "${diff}" || [ $? -eq 1 ]; } | awk '{ if (length($0) > n) n = length($0) } END { print n + 0 }')
fence_bytes=$((longest > 2 ? longest + 1 : 3))

# Whether the diff certainly has no match: a `grep` that fails is no proof.
lacks() { # <grep arguments>
  local status=0
  LC_ALL=C.UTF-8 grep -qa "$@" "${diff}" 2>/dev/null || status=$?
  [ "${status}" -eq 1 ]
}

# shellcheck disable=SC2016 # the backticks are Markdown
if [ -n "${hidden}" ]; then
  :
elif [ "$(($(wc -c <"${diff}") + 2 * fence_bytes))" -gt "${max_bytes}" ]; then
  hidden='The diff is too long for a comment.'
# Control characters apart from tabs, format characters such as bidirectional controls, private-use characters
elif ! iconv -f UTF-8 -t UTF-8 "${diff}" >/dev/null 2>&1 || ! lacks -P '[^\P{Cc}\t]|[\p{Cf}\p{Co}]'; then
  hidden='The diff is not shown here because it may hold characters that a comment does not show, such as carriage returns or bidirectional controls.'
# The comment for `rcc` is found by this text anywhere in a comment, and would replace this one.
elif ! lacks -F 'thollander/actions-comment-pull-request'; then
  hidden='The diff is not shown here because it holds a text by which a workflow finds its own comments.'
fi

# Whether the diff changes a file with one of these extensions.
# git ends a name that contains a space with a tab, and quotes unusual ones.
changes() { # <extensions>
  grep -qaE "^\+\+\+ \"?b/.*\.($1)\"?"$'\t'"?\$" "${diff}"
}

# Outside the repository, so that no file of the artifact lands in it
dir="../format-diff-${RUN_ID}"

# shellcheck disable=SC2016 # the backticks are Markdown
{
  echo "${tag}"
  echo '## Formatting needed'
  echo
  echo "The \`format-suggest\` check found formatting to fix in ${HEAD_SHA}."
  [ -z "${hidden}" ] || echo "${hidden} **Look at the downloaded file before you apply it**, for example with \`cat -v\`."
  echo
  echo 'To get the diff, run this from the top of the repository:'
  echo
  echo '```bash'
  echo "gh run download ${RUN_ID} --repo ${REPO} --name format-diff --dir ${dir}"
  echo '```'
  echo
  echo 'To apply it, run this in the same place:'
  echo
  echo '```bash'
  echo "git apply ${dir}/format.diff"
  echo '```'
  echo
  if [ -z "${hidden}" ]; then
    echo 'Without `gh`, save the diff below to a file that ends with a line break, which copying may drop, and run `git apply` on that file.'
  else
    echo "Without \`gh\`, download the \`format-diff\` artifact from [the run](https://github.com/${REPO}/actions/runs/${RUN_ID})."
  fi
  if changes '[rR]'; then
    echo 'For R sources, you can also run `air format .`.'
  fi
  if changes 'c|cc|cpp|h|hpp'; then
    echo 'For C and C++ sources, you can also run `clang-format -i` (version 21) on the files in the diff.'
  fi
  echo 'If the diff lists files you did not touch or does not apply, update your branch from the base branch and push it, so that this check runs again.'
  echo
  if [ -z "${hidden}" ]; then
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

# Two jobs at once can both have posted: keep one comment.
ids=$(find_comments)
# shellcheck disable=SC2086 # one word per id
set -- ${ids}
if [ $# -gt 0 ]; then
  gh api --silent -X PATCH "repos/${REPO}/issues/comments/$1" -F "body=@${body}"
  echo "Updated comment $1."
  shift
  delete_comments "$@"
else
  gh api --silent -X POST "repos/${REPO}/issues/${PR_NUMBER}/comments" -F "body=@${body}"
  echo "Posted a comment."
fi
