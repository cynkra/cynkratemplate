#!/usr/bin/env bash

# Test for `format-comment.sh`, run on pull requests by `.github/workflows/custom/before-install`.
# It runs the script with a stand-in for `gh` on the PATH.

set -euo pipefail

dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

tmp=$(mktemp -d)
trap 'rm -rf "${tmp}"' EXIT
mkdir "${tmp}/bin"

# The stand-in serves artifacts.json,
# records every request in `requests`, each write in `calls`, and the body it sends in `body`.
cat >"${tmp}/bin/gh" <<'EOS'
#!/usr/bin/env bash
set -euo pipefail
method=GET path=''
shift
while [ $# -gt 0 ]; do
  case "$1" in
    -X) method=$2; shift ;;
    -f) printf '%s\n' "${2#body=}" >"${FAKE}/body"; shift ;;
    --silent) ;;
    *) path=$1 ;;
  esac
  shift
done
echo "${method} ${path}" >>"${FAKE}/requests"
[ ! -e "${FAKE}/broken" ] || exit 1
case "${method} ${path}" in
  "GET repos/o/r/actions/runs/1/artifacts?name="*) cat "${FAKE}/artifacts.json" ;;
  "GET "*) echo "Unexpected: ${path}" >&2; exit 1 ;;
  *) echo "${method} ${path}" >>"${FAKE}/calls" ;;
esac
EOS
chmod +x "${tmp}/bin/gh"
export PATH="${tmp}/bin:${PATH}" FAKE="${tmp}"
export REPO=o/r RUN_ID=1 PR_NUMBER=7 HEAD_SHA=0123456789012345678901234567890123456789
# An old caller sets none of these.
unset RUN_ATTEMPT RUN_STARTED_AT ARTIFACT FINDING GITHUB_SERVER_URL

failures=0
fail() {
  echo "NOT OK   $1" >&2
  failures=$((failures + 1))
}

# Runs the script and compares the writes it made.
expect() { # <label> <want calls> [<conclusion>]
  rm -f "${tmp}/calls" "${tmp}/body" "${tmp}/requests"
  touch "${tmp}/calls" "${tmp}/body" "${tmp}/requests"
  if ! CONCLUSION=${3-failure} bash "${dir}/format-comment.sh" >"${tmp}/log" 2>&1; then
    fail "$1: the script failed: $(cat "${tmp}/log")"
  elif [ "$(cat "${tmp}/calls")" != "$2" ]; then
    fail "$1: want '$2', got '$(cat "${tmp}/calls")'"
  elif grep -qE '/zip|/comments\?|PATCH|DELETE' "${tmp}/requests"; then
    fail "$1: unwanted requests: $(cat "${tmp}/requests")"
  elif grep -q secret-name "${tmp}/log" "${tmp}/body"; then
    fail "$1: the name of the artifact got out"
  else
    echo "ok       $1"
  fi
}
body() { # <want>
  [ "$(cat "${tmp}/body")" = "$1" ] || fail "  want the comment '$1', got '$(cat "${tmp}/body")'"
}

post='POST repos/o/r/issues/7/comments'
text="The formatting check found something to fix in ${HEAD_SHA}."
tail='says how to apply it.'
one='{"artifacts": [{"id": 5, "name": "secret-name", "expired": false, "created_at": "2026-12-31T17:52:21Z"}]}'
echo "${one}" >"${tmp}/artifacts.json"

expect "a failure with an artifact" "${post}"
body "${text} [The summary of the run](https://github.com/o/r/actions/runs/1) ${tail}"
grep -qxF 'GET repos/o/r/actions/runs/1/artifacts?name=format-diff&per_page=100' "${tmp}/requests" ||
  fail "  the default artifact is not asked for"
expect "a second run posts again" "${post}"
expect "a success posts nothing" "" success

RUN_ATTEMPT=2 GITHUB_SERVER_URL=https://example.com expect "a later attempt on another server" "${post}"
body "${text} [The summary of the run](https://example.com/o/r/actions/runs/1/attempts/2) ${tail}"

# As `commit-suggest.yaml` calls it for `rcc`
# shellcheck disable=SC2016 # the backticks are Markdown
export ARTIFACT=changes-patch FINDING='The `rcc` check has changes to apply'
expect "a failed rcc run with a patch" "${post}"
body "${FINDING} in ${HEAD_SHA}. [The summary of the run](https://github.com/o/r/actions/runs/1) ${tail}"
grep -qF 'artifacts?name=changes-patch&' "${tmp}/requests" || fail "  the patch is not asked for"
unset ARTIFACT FINDING

RUN_STARTED_AT=2026-12-31T17:52:22Z expect "an artifact of an earlier attempt" ""
RUN_STARTED_AT=2026-12-31T17:52:21Z expect "an artifact from the start of the attempt" "${post}"
RUN_STARTED_AT=2026-12-31T17:00:00Z expect "an artifact of this attempt" "${post}"

echo '{"artifacts": []}' >"${tmp}/artifacts.json"
expect "a failure without an artifact" ""
echo '{"artifacts": [{"id": 5, "name": "secret-name", "expired": true}]}' >"${tmp}/artifacts.json"
expect "an expired artifact" ""
echo "${one}" >"${tmp}/artifacts.json"

touch "${tmp}/broken"
rm -f "${tmp}/requests"
if CONCLUSION=failure bash "${dir}/format-comment.sh" >/dev/null 2>&1 || grep -q POST "${tmp}/requests"; then
  fail "a failed lookup passes"
else
  echo "ok       a failed lookup fails the script and posts nothing"
fi
rm "${tmp}/broken"

rejects() { # <name> <value>
  rm -f "${tmp}/requests"
  if env CONCLUSION=failure "$1=$2" bash "${dir}/format-comment.sh" >/dev/null 2>&1 || [ -e "${tmp}/requests" ]; then
    fail "$1='$2' is accepted"
  else
    echo "ok       $1='$2' is rejected"
  fi
}
# shellcheck disable=SC2016 # nothing is to expand
for value in 'main' '1;id' '$(id)' '1/../2' $'1\n2'; do
  rejects RUN_ID "${value}"
  rejects RUN_ATTEMPT "${value}"
  rejects PR_NUMBER "${value}"
done
rejects HEAD_SHA 'x](https://example.com)'
rejects HEAD_SHA 0123456
rejects RUN_STARTED_AT '2026-12-31'
rejects RUN_STARTED_AT '" or true or "'
rejects ARTIFACT 'x&per_page=1'

if [ "${failures}" -ne 0 ]; then
  echo "${failures} test(s) failed." >&2
  exit 1
fi

echo "All tests passed."
