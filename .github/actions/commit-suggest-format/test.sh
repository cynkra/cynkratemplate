#!/usr/bin/env bash

# Test for `format-comment.sh`, run on pull requests by `.github/workflows/custom/before-install`.
# It runs the script against prepared archives, hostile ones among them, with a stand-in for `gh` on the PATH.

set -euo pipefail

dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

tmp=$(mktemp -d)
trap 'rm -rf "${tmp}"' EXIT
mkdir "${tmp}/bin" "${tmp}/cwd"

# The stand-in serves artifacts.json, artifact.zip and comments.json, applies `--jq`,
# returns only the first comment without `--paginate`,
# and records each write in `calls` and the body it sends in `body`.
cat >"${tmp}/bin/gh" <<'EOS'
#!/usr/bin/env bash
set -euo pipefail
method=GET path='' jq='' page='.[:1]'
shift
while [ $# -gt 0 ]; do
  case "$1" in
    -X) method=$2; shift ;;
    -F) cp "${2#body=@}" "${FAKE}/body"; shift ;;
    --jq) jq=$2; shift ;;
    --paginate) page=. ;;
    --silent) ;;
    *) path=$1 ;;
  esac
  shift
done
case "${method} ${path}" in
  "GET repos/o/r/issues/7/comments?per_page=100") jq "${page}" "${FAKE}/comments.json" | jq -r "${jq}" ;;
  "GET repos/o/r/actions/runs/1/artifacts?name=format-diff&per_page=100") jq -r "${jq}" "${FAKE}/artifacts.json" ;;
  "GET repos/o/r/actions/artifacts/5/zip") cat "${FAKE}/artifact.zip" ;;
  "GET "*) echo "Unexpected: ${path}" >&2; exit 1 ;;
  *) echo "${method} ${path}" >>"${FAKE}/calls" ;;
esac
EOS
chmod +x "${tmp}/bin/gh"
export PATH="${tmp}/bin:${PATH}" FAKE="${tmp}" TMPDIR="${tmp}"
export REPO=o/r RUN_ID=1 PR_NUMBER=7 HEAD_SHA=0123456789012345678901234567890123456789

# Builds artifact.zip from Python source that writes to the archive `z`.
archive() { # <python>
  python3 -I - "${tmp}/artifact.zip" "$1" <<'EOS'
import stat, sys, warnings, zipfile
warnings.simplefilter("ignore")
def link(name, target):
    info = zipfile.ZipInfo(name)
    info.create_system = 3
    info.external_attr = (stat.S_IFLNK | 0o777) << 16
    z.writestr(info, target)
def diff(line, path="R/a.R"):
    return f"diff --git a/{path} b/{path}\n--- a/{path}\n+++ b/{path}\n@@ -1 +1 @@\n-x\n+{line}\n"
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED) as z:
    exec(sys.argv[2])
EOS
}

one='{"artifacts": [{"id": 5, "size_in_bytes": 100, "expired": false}]}'
rcc='{"id": 20, "user": {"login": "github-actions[bot]"}, "body": "## Formatting suggestions available\n<!-- format-suggest -->"}'
person='{"id": 21, "user": {"login": "someone"}, "body": "<!-- format-suggest -->\nMine"}'
own='{"id": 22, "user": {"login": "github-actions[bot]"}, "body": "<!-- format-suggest -->\n## Formatting needed"}'

failures=0
fail() {
  echo "NOT OK   $1" >&2
  failures=$((failures + 1))
}

# Runs the script and compares the writes it made.
expect() { # <label> <want calls> [<conclusion>]
  rm -f "${tmp}/calls" "${tmp}/body"
  touch "${tmp}/calls" "${tmp}/body"
  if ! (cd "${tmp}/cwd" && CONCLUSION=${3-failure} bash "${dir}/format-comment.sh") >"${tmp}/log" 2>&1; then
    fail "$1: the script failed: $(cat "${tmp}/log")"
  elif [ "$(cat "${tmp}/calls")" != "$2" ]; then
    fail "$1: want '$2', got '$(cat "${tmp}/calls")'"
  elif [ -n "$(ls -A "${tmp}/cwd")" ] || [ -e "${tmp}/evil" ]; then
    fail "$1: files were written"
  elif [ "$(grep -cvE '^(Posted|Updated|Deleted|The (run|artifact)) ' "${tmp}/log")" != 0 ]; then
    fail "$1: unexpected output"
  elif [ "$(wc -m <"${tmp}/body")" -gt 65536 ]; then
    fail "$1: the comment is too long"
  else
    echo "ok       $1"
  fi
}
has() { grep -qF -- "$1" "${tmp}/body" || fail "  the comment lacks: $1"; }
line() { grep -qxF -- "$1" "${tmp}/body" || fail "  the comment lacks the line: $1"; }
lacks() { ! grep -qF -- "$1" "${tmp}/body" || fail "  the comment has: $1"; }
# The comment links to the run, and shows nothing of the diff.
linked() { # <reason>
  has "$1"
  has 'Look at the downloaded file before you apply it'
  has '(https://github.com/o/r/actions/runs/1)'
  lacks '<details>'
  lacks 'diff --git'
}

post='POST repos/o/r/issues/7/comments'
echo "${one}" >"${tmp}/artifacts.json"
echo '[]' >"${tmp}/comments.json"

archive 'z.writestr("format.diff", diff("y"))'
expect "a diff of R code" "${post}"
[ "$(head -n 1 "${tmp}/body")" = '<!-- format-suggest -->' ] || fail "  the tag is not the first line"
line '```diff'
[ "$(grep -cx '```' "${tmp}/body")" = 3 ] || fail "  the fences are not closed"
has '+y'
line 'gh run download 1 --repo o/r --name format-diff --dir ../format-diff-1'
line 'git apply ../format-diff-1/format.diff'
has 'air format .'
lacks 'clang-format'
lacks '/apply-patch'

archive 'z.writestr("format.diff", diff("y", "src/a b.cpp").replace("b.cpp\n@@", "b.cpp\t\n@@"))'
expect "a diff of C++ code" "${post}"
has 'clang-format -i'
lacks 'air format'

# The comment is told apart from others
archive 'z.writestr("format.diff", diff("y"))'
echo "[${rcc}, ${person}]" >"${tmp}/comments.json"
expect "comments of others are left alone" "${post}"
expect "a success deletes no comment of others" "" success
echo "[${rcc}, ${person}, ${own}]" >"${tmp}/comments.json"
expect "an existing comment is updated" "PATCH repos/o/r/issues/comments/22"
expect "a success deletes the comment" "DELETE repos/o/r/issues/comments/22" success

other=${own/22/23}
echo "[${rcc}, ${own}, ${other}]" >"${tmp}/comments.json"
expect "of two comments, one is kept" $'PATCH repos/o/r/issues/comments/22\nDELETE repos/o/r/issues/comments/23'
expect "a success deletes both comments" $'DELETE repos/o/r/issues/comments/22\nDELETE repos/o/r/issues/comments/23' success

# Runs that say nothing about the formatting
echo '{"artifacts": []}' >"${tmp}/artifacts.json"
expect "a failure without an artifact" ""
echo "[${own}]" >"${tmp}/comments.json"
expect "a canceled run deletes nothing" "" cancelled
echo '[]' >"${tmp}/comments.json"
echo '{"artifacts": [{"id": 5, "size_in_bytes": 100, "expired": true}]}' >"${tmp}/artifacts.json"
expect "an expired artifact" ""
echo '{"artifacts": [{"id": 5, "size_in_bytes": 1, "expired": false}, {"id": 4, "size_in_bytes": 1, "expired": false}]}' >"${tmp}/artifacts.json"
echo '[]' >"${tmp}/comments.json"
expect "the newest of two artifacts" "${post}"
echo "${one}" >"${tmp}/artifacts.json"

# Archives without a usable diff
echo 'no archive' >"${tmp}/artifact.zip"
expect "not an archive" ""
archive 'z.writestr("format.diff", "")'
expect "an empty diff" ""
archive 'z.writestr("other.diff", diff("y")); z.writestr("sub/format.diff", diff("y"))'
expect "other files only" ""

# Unexpected files, paths and links
archive 'z.writestr("../evil", "x"); z.writestr("../../evil", "x"); z.writestr("body.md", "x"); z.writestr("format.diff", diff("y"))'
expect "paths that leave the directory" "${post}"
has '+y'
archive 'link("format.diff", "/etc/passwd")'
expect "the diff is a symbolic link" "${post}"
lacks 'root:'
archive 'link("d", ".."); z.writestr("d/evil", "x"); z.writestr("format.diff", diff("y"))'
expect "a symbolic link to a directory" "${post}"

# Breaking out of the fence
# shellcheck disable=SC2016 # the backticks are Markdown
archive 'z.writestr("format.diff", diff("y") + "```\n</details>\n@someone <b>x</b>\n`````\n[x](https://example.com)")'
expect "backticks, a mention, HTML and a link" "${post}"
line '``````diff'
line '``````'

archive 'z.writestr("format.diff", "::error::x\n::add-mask::x\n" + diff("y"))'
expect "workflow commands" "${post}"

# Characters a reader would not see, and bytes that JSON cannot hold
for code in 0x00 0x0d 0x1b 0x200b 0x202e 0x2066 0xe000 0xe0041; do
  archive "z.writestr('format.diff', diff('a' + chr(${code}) + 'b'))"
  expect "the character ${code}" "${post}"
  linked 'characters that a comment does not show'
done
archive 'z.writestr("format.diff", diff("y").encode() + b"\xff\n")'
expect "invalid UTF-8" "${post}"
linked 'characters that a comment does not show'
archive 'z.writestr("format.diff", diff("\t\u00e9\u4e2d"))'
expect "a tab and other scripts are fine" "${post}"
has '<details>'

# The tag by which the comment for `rcc` is found
archive "z.writestr('format.diff', diff('<!-- thollander/actions-comment-pull-request \"formatting-suggestions\" -->'))"
expect "the tag of the other comment" "${post}"
linked 'finds its own comments'
lacks 'thollander'

# Size
archive 'd = diff("y"); z.writestr("format.diff", d + "z" * (59993 - len(d)) + "\n")'
expect "the longest diff that is shown" "${post}"
has '<details>'
archive 'd = diff("`" * 30000); z.writestr("format.diff", d)'
expect "a long run of backticks" "${post}"
linked 'too long'
archive 'z.writestr("format.diff", diff("y") + "z" * 60000 + diff("y", "src/a.c"))'
expect "a diff that is too long" "${post}"
linked 'too long'
has 'air format .'
has 'clang-format -i'
# The C file lies beyond the part that is read
archive 'z.writestr("format.diff", diff("y") + "z" * 300000000 + "\n" + diff("y", "src/a.c"))'
expect "a small archive with a huge diff" "${post}"
linked 'too long'
lacks 'clang-format'
echo '{"artifacts": [{"id": 5, "size_in_bytes": 20000000000, "expired": false}]}' >"${tmp}/artifacts.json"
rm "${tmp}/artifact.zip"
expect "a huge archive, not downloaded" "${post}"
linked 'too long'

# A check that fails proves nothing
echo "${one}" >"${tmp}/artifacts.json"
archive 'z.writestr("format.diff", diff("y"))'
cat >"${tmp}/bin/grep" <<'EOS'
#!/usr/bin/env bash
[ "${BROKEN_GREP-}" != 1 ] || [ "$2" != -P ] || exit 2
exec /usr/bin/grep "$@"
EOS
chmod +x "${tmp}/bin/grep"
BROKEN_GREP=1 expect "the check for characters fails" "${post}"
linked 'characters that a comment does not show'

if (HEAD_SHA='x](https://example.com)' CONCLUSION=failure bash "${dir}/format-comment.sh") >/dev/null 2>&1; then
  fail "a commit that is none is accepted"
else
  echo "ok       a commit that is none"
fi

if [ "${failures}" -ne 0 ]; then
  echo "${failures} test(s) failed." >&2
  exit 1
fi

echo "All tests passed."
