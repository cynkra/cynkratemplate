#!/bin/bash
# Check offline that the shard's check phase can load its own tooling when the
# package under test is one of the tooling's imports.
#
# The shard's shared library is also the driver's: rcmdcheck and its imports
# were installed there before the shard started. The install phase unlinks the
# package under test from it and installs the CRAN release into `lib-old`
# instead, which only the `R CMD check` children see through `R_LIBS`. With
# rprojroot under test, `rcmdcheck::parse_check()` in the driver then failed
# with "there is no package called 'rprojroot'", and every check came back as
# "no readable result". append_lib_path() in util.R is what the check phase
# calls to see `lib-old` too.
#
# The scratch layout mirrors the shard's: a `lib` holding rcmdcheck and its
# dependencies, symlinked from this machine's libraries, minus rprojroot; and
# a `lib-old` holding rprojroot alone. R runs with `--vanilla` and its
# R_LIBS, R_LIBS_USER and R_LIBS_SITE pointing at the scratch directory, so no
# other library can supply rprojroot. Two things are checked.
#
#   1. The control: without append_lib_path(), parse_check() fails the way it
#      did in the shard, so the layout does reproduce the bug.
#   2. With it, a fixture 00check.log parses, the shared library is still
#      first in `.libPaths()`, and `lib-old` comes after the system library.
#
# Needs R with rcmdcheck installed; runs in a few seconds.
#
# Usage:
#   .github/actions/revdep2/test.sh
#
# Environment variables:
#   KEEP - if non-empty, do not delete the scratch directory

set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SCRATCH=$(mktemp -d)
[ -n "${KEEP:-}" ] || trap 'rm -rf "$SCRATCH"' EXIT
[ -z "${KEEP:-}" ] || echo "scratch: $SCRATCH"

pass=0
fail=0
ok() { pass=$((pass + 1)); echo "  ok   $1"; }
no() { fail=$((fail + 1)); echo "  FAIL $1"; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else no "$1"; echo "         actual: $2"; echo "       expected: $3"; fi; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) no "$1"; echo "       missing: $3" ;; esac; }

# --- the libraries -------------------------------------------------------------

LIB=$SCRATCH/lib
LIB_OLD=$SCRATCH/work/lib-old
mkdir -p "$LIB" "$LIB_OLD"

# rcmdcheck's recursive hard dependencies, wherever this machine has them,
# minus the base packages: those ship with R, in the system library the test R
# still sees.
Rscript --vanilla -e '
  deps <- tools::package_dependencies(
    "rcmdcheck",
    db = utils::installed.packages(),
    which = c("Depends", "Imports", "LinkingTo"),
    recursive = TRUE
  )[[1]]
  base <- rownames(utils::installed.packages(priority = "base"))
  for (p in setdiff(c("rcmdcheck", deps), base)) cat(find.package(p), "\n", sep = "")
' >"$SCRATCH/packages"
grep -q '/rprojroot$' "$SCRATCH/packages" || {
  echo "rcmdcheck no longer imports rprojroot; pick another import" >&2
  exit 1
}
while read -r dir; do
  case "$dir" in
    */rprojroot) ln -s "$dir" "$LIB_OLD/" ;;
    *) ln -s "$dir" "$LIB/" ;;
  esac
done <"$SCRATCH/packages"

mkdir -p "$SCRATCH/empty"
run_r() {
  R_LIBS="$LIB" R_LIBS_USER="$SCRATCH/empty" R_LIBS_SITE="$SCRATCH/empty" \
    Rscript --vanilla "$@"
}

# --- the fixture -----------------------------------------------------------------

LOG=$SCRATCH/work/check/foo/old/foo.Rcheck/00check.log
mkdir -p "$(dirname "$LOG")"
# ASCII quotes, as R writes them outside a UTF-8 locale; parse_check() reads
# both.
cat >"$LOG" <<EOF
* using log directory '$(dirname "$LOG")'
* using R version 4.5.3 (2026-03-11)
* using platform: x86_64-pc-linux-gnu
* checking for file 'foo/DESCRIPTION' ... OK
* this is package 'foo' version '1.0.0'
* checking top-level files ... NOTE
Non-standard file/directory found at top level:
  'stray'
* DONE

Status: 1 NOTE
EOF

# What the shard's read_side() does with a log, reduced to what is compared.
DRIVER=$SCRATCH/driver.R
cat >"$DRIVER" <<'EOF'
args <- commandArgs(trailingOnly = TRUE)
source(file.path(args[[1]], "util.R"))
lib <- .libPaths()[[1]]
if (identical(args[[2]], "append")) {
  append_lib_path(args[[3]])
}
cat("first:", lib == .libPaths()[[1]], "\n")
cat("old-last:", utils::tail(.libPaths(), 1) == normalizePath(args[[3]]), "\n")
cat("old-after-system:", match(normalizePath(args[[3]]), .libPaths()) >
  match(normalizePath(.Library), .libPaths()), "\n")
res <- tryCatch(
  rcmdcheck::parse_check(args[[4]]),
  error = function(e) conditionMessage(e)
)
if (is.character(res)) {
  cat("error:", res, "\n")
} else {
  cat(
    "parsed:", res$package, res$version,
    sprintf("%dE %dW %dN", length(res$errors), length(res$warnings), length(res$notes)),
    "\n"
  )
}
EOF

echo "== 1. the control: no append_lib_path() =="
out1=$(run_r "$DRIVER" "$HERE" none "$LIB_OLD" "$LOG" 2>&1 || true)
is "the shared library is the test R's first" "$(grep '^first:' <<<"$out1")" "first: TRUE "
# Quoted with ‘’ or '' by locale; the test does not pin one.
has "parse_check() fails for want of rprojroot" \
  "$(grep '^error:' <<<"$out1" | tr -d "‘’'")" "there is no package called rprojroot"

echo
echo "== 2. with append_lib_path() =="
out2=$(run_r "$DRIVER" "$HERE" append "$LIB_OLD" "$LOG" 2>&1 || true)
is "the shared library is still first" "$(grep '^first:' <<<"$out2")" "first: TRUE "
is "lib-old is last" "$(grep '^old-last:' <<<"$out2")" "old-last: TRUE "
is "after the system library" "$(grep '^old-after-system:' <<<"$out2")" \
  "old-after-system: TRUE "
is "parse_check() reads the log" "$(grep -E '^(parsed|error):' <<<"$out2")" \
  "parsed: foo 1.0.0 0E 0W 1N "

if [ "$fail" -gt 0 ]; then
  echo
  echo "--- control:"
  sed 's/^/    /' <<<"$out1"
  echo "--- with append_lib_path():"
  sed 's/^/    /' <<<"$out2"
fi

echo
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
