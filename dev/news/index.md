# Changelog

## cynkratemplate 0.0.2.9045

### Bug fixes

- Write the `rcc` status from the run’s current state, not from the
  event ([\#187](https://github.com/cynkra/cynkratemplate/issues/187)).

## cynkratemplate 0.0.2.9044

### Bug fixes

- Let the `revdep2` check phase load tooling that imports the package
  under test
  ([\#182](https://github.com/cynkra/cynkratemplate/issues/182)).

### Continuous integration

- Check release-named branches and deploy the site from them
  ([\#181](https://github.com/cynkra/cynkratemplate/issues/181)).

## cynkratemplate 0.0.2.9043

### Chore

- Auto-update from GitHub Actions.

  Run:
  <https://github.com/cynkra/cynkratemplate/actions/runs/47011975308>

## cynkratemplate 0.0.2.9042

### Bug fixes

- Upgrade outdated dependencies of dev packages and install unsupported
  Remotes with pak
  ([\#180](https://github.com/cynkra/cynkratemplate/issues/180)).

## cynkratemplate 0.0.2.9041

### Bug fixes

- Install dev dependencies from the universe-wide r-universe repository
  ([\#179](https://github.com/cynkra/cynkratemplate/issues/179)).

### Features

- Make committing the revdep report a `commit` input, and point the
  release pull request at the run
  ([\#178](https://github.com/cynkra/cynkratemplate/issues/178)).

- Check the reverse dependencies including Suggests by default
  ([\#176](https://github.com/cynkra/cynkratemplate/issues/176)).

### Continuous integration

- Retry the R versions lookup, fall back when svn.r-project.org is
  unreachable, and install missing packages
  ([\#177](https://github.com/cynkra/cynkratemplate/issues/177)).

### Performance

#### revdepx

- Compile the dev binary through ccache
  ([\#172](https://github.com/cynkra/cynkratemplate/issues/172)).

## cynkratemplate 0.0.2.9040

### Features

#### ci

- Serve the per-commit check scripts as actions
  ([\#170](https://github.com/cynkra/cynkratemplate/issues/170)).

### Chore

- Auto-update from GitHub Actions.

  Run:
  <https://github.com/cynkra/cynkratemplate/actions/runs/45921624058>

### Continuous integration

- Accept snapshots even when the package masks base functions
  ([\#174](https://github.com/cynkra/cynkratemplate/issues/174)).

- Remove reverse dependencies recursively before checking
  ([\#173](https://github.com/cynkra/cynkratemplate/issues/173)).

## cynkratemplate 0.0.2.9039

### Features

#### ci

- Delete a PR’s head branch once the PR is closed
  ([\#169](https://github.com/cynkra/cynkratemplate/issues/169)).

### Continuous integration

- Move the common actions to their latest major versions
  ([\#171](https://github.com/cynkra/cynkratemplate/issues/171)).

## cynkratemplate 0.0.2.9038

### Continuous integration

- Call the shared tarball actions at [@main](https://github.com/main)
  ([\#167](https://github.com/cynkra/cynkratemplate/issues/167)).

## cynkratemplate 0.0.2.9037

### Features

#### ci

- Build the source tarball once per check run, check that file, and
  upload it
  ([\#162](https://github.com/cynkra/cynkratemplate/issues/162)).

### Continuous integration

- Skip checks for documentation-only pull requests
  ([\#101](https://github.com/cynkra/cynkratemplate/issues/101)).

- Check pull requests against release branches
  ([\#163](https://github.com/cynkra/cynkratemplate/issues/163)).

## cynkratemplate 0.0.2.9036

### Features

- Ship the cynkra favicon as a template asset (cynkra/indiedown#9,
  [\#158](https://github.com/cynkra/cynkratemplate/issues/158)).

## cynkratemplate 0.0.2.9035

### Chore

- Auto-update from GitHub Actions.

  Run:
  <https://github.com/cynkra/cynkratemplate/actions/runs/38014208608>

## cynkratemplate 0.0.2.9034

### Features

#### ci

- Render the README by default, with `false` to opt out
  ([\#153](https://github.com/cynkra/cynkratemplate/issues/153)).

#### ci

- Render `README.md` and `index.md` in CI
  ([\#118](https://github.com/cynkra/cynkratemplate/issues/118)).

#### ci

- Add the `render-readme` action
  ([\#136](https://github.com/cynkra/cynkratemplate/issues/136)).

#### ci

- Compute the coverage in the smoke test for every run
  ([\#152](https://github.com/cynkra/cynkratemplate/issues/152)).

### Documentation

#### actions

- Say that `after-install` appends to `~/.R/Makevars`
  ([\#154](https://github.com/cynkra/cynkratemplate/issues/154)).

### Refactoring

#### ci

- Serve the revdep scripts with the actions instead of copying them
  ([\#149](https://github.com/cynkra/cynkratemplate/issues/149)).

#### ci

- Run the two matrix scripts from a file beside their action again
  ([\#148](https://github.com/cynkra/cynkratemplate/issues/148)).

## cynkratemplate 0.0.2.9033

### Bug fixes

#### revdep2

- Let a slice with no packages check nothing instead of failing
  ([\#150](https://github.com/cynkra/cynkratemplate/issues/150)).

### Features

#### ci

- Run R-hub checks on every `cran-*` push, through `rhub-setup` and
  `rhub-check` actions
  ([\#145](https://github.com/cynkra/cynkratemplate/issues/145)).

#### ci

- Report coverage on pull requests from this repository
  ([\#146](https://github.com/cynkra/cynkratemplate/issues/146)).

- Autolink inline code in the README’s prose
  ([\#135](https://github.com/cynkra/cynkratemplate/issues/135)).

- Build a binary package in every check job and share it as an artifact
  ([\#141](https://github.com/cynkra/cynkratemplate/issues/141)).

- Add `build-binary` and `install-binary` actions
  ([\#142](https://github.com/cynkra/cynkratemplate/issues/142)).

### Continuous integration

- Bound every job with `timeout-minutes`
  ([\#144](https://github.com/cynkra/cynkratemplate/issues/144)).

## cynkratemplate 0.0.2.9032

### Bug fixes

#### ci

- Collect the fleet’s workflow fixes after the move to central actions
  ([\#139](https://github.com/cynkra/cynkratemplate/issues/139)).

### Documentation

- Break lines at meaning boundaries
  ([\#128](https://github.com/cynkra/cynkratemplate/issues/128)).

- Render `README.md` from a new `README.Rmd`
  ([\#127](https://github.com/cynkra/cynkratemplate/issues/127)).

## cynkratemplate 0.0.2.9031

### Bug fixes

- Qualify base calls in the roxygenize action with `base::`
  ([\#137](https://github.com/cynkra/cynkratemplate/issues/137)).

## cynkratemplate 0.0.2.9030

### Bug fixes

#### ci

- Inline the two scripts that an action can no longer reach
  ([\#134](https://github.com/cynkra/cynkratemplate/issues/134)).

### Chore

- Remove Copilot setup steps.

## cynkratemplate 0.0.2.9029

### Bug fixes

#### ci

- Keep the raw name expression out of the running job’s step list
  ([\#119](https://github.com/cynkra/cynkratemplate/issues/119)).

#### fledge

- Push the bump to the default branch wherever that is allowed
  ([\#117](https://github.com/cynkra/cynkratemplate/issues/117)).

#### ci

- Make a failing `rcc` run say what failed, and link to it
  ([\#115](https://github.com/cynkra/cynkratemplate/issues/115)).

#### ci

- Exempt deprecation warnings from the roxygenize warning gate
  ([\#114](https://github.com/cynkra/cynkratemplate/issues/114)).

### Features

- Add
  [`readme_document()`](https://cynkratemplate.cynkra.com/dev/reference/readme_document.md)
  to build `README.md` and `index.md` together
  ([\#116](https://github.com/cynkra/cynkratemplate/issues/116)).

### Refactoring

#### ci

- Serve the actions from this repository instead of copying them
  ([\#121](https://github.com/cynkra/cynkratemplate/issues/121)).

#### ci

- Move every script out of the workflows and into a named action
  ([\#120](https://github.com/cynkra/cynkratemplate/issues/120)).

## cynkratemplate 0.0.2.9028

### Bug fixes

#### ci

- Survive an archived CRAN package, and install it from where it still
  lives ([\#112](https://github.com/cynkra/cynkratemplate/issues/112)).

### Continuous integration

- Fail the roxygenize step on roxygen2 warnings
  ([\#111](https://github.com/cynkra/cynkratemplate/issues/111)).

### Performance

#### revdepx

- Compile the revdeps’ checks through ccache
  ([\#113](https://github.com/cynkra/cynkratemplate/issues/113)).

## cynkratemplate 0.0.2.9027

### Bug fixes

#### ci

- Backport kit fixes from `rigraph`, `duckdb-r` and `dm`.

### Features

#### ci

- Align the `revdep2`, `revdep4` and `revdepx` subsystems with
  `rigraph`.

## cynkratemplate 0.0.2.9026

### Continuous integration

- Wrap the commit status update into an action.

- Route ccache through one-word compiler wrappers on Unix.

## cynkratemplate 0.0.2.9025

### Continuous integration

- Name every step and restore the log entry `setup-pandoc` swallows.

## cynkratemplate 0.0.2.9024

### Continuous integration

- Add sharded `revdep2` workflow.

- Harden `workflow_run` workflows against untrusted pull requests
  ([\#106](https://github.com/cynkra/cynkratemplate/issues/106)).

- Pin third-party actions to commits and let Renovate keep them pinned
  ([\#105](https://github.com/cynkra/cynkratemplate/issues/105)).

## cynkratemplate 0.0.2.9023

### Chore

- Auto-update from GitHub Actions.

  Run:
  <https://github.com/cynkra/cynkratemplate/actions/runs/30967492786>

### Continuous integration

- Give every workflow and job an explicit `permissions` block
  ([\#103](https://github.com/cynkra/cynkratemplate/issues/103)).

- Remove unused pr-commands workflow.

- Pass workflow context through the environment, not into script text
  ([\#102](https://github.com/cynkra/cynkratemplate/issues/102)).

- Add a Windows arm64 (`windows-11-arm`) check on R-release
  ([\#99](https://github.com/cynkra/cynkratemplate/issues/99)).

## cynkratemplate 0.0.2.9022

### Continuous integration

- Run all smoke-test checks even when one fails
  ([\#97](https://github.com/cynkra/cynkratemplate/issues/97)).

- Apply matrix `env` vars in the workflow, not in custom actions
  ([\#95](https://github.com/cynkra/cynkratemplate/issues/95)).

- Link the responsible workflow run in snapshot update PRs
  ([\#96](https://github.com/cynkra/cynkratemplate/issues/96)).

## cynkratemplate 0.0.2.9021

### Continuous integration

- Lock down `format-suggest` egress (audit → block)
  ([\#94](https://github.com/cynkra/cynkratemplate/issues/94)).

## cynkratemplate 0.0.2.9020

### Bug fixes

#### ci

- Emit empty package matrix when there are no (rev)deps.

### Continuous integration

- Harden `format-suggest` against `pull_request_target` pwn requests
  ([\#93](https://github.com/cynkra/cynkratemplate/issues/93)).

## cynkratemplate 0.0.2.9019

### Continuous integration

- Move GHA runners to Ubuntu 26.04 and add ragged Linux arm64 matrix
  ([\#88](https://github.com/cynkra/cynkratemplate/issues/88)).

## cynkratemplate 0.0.2.9018

### Continuous integration

- Centralize R-CMD-check / install / roxygenize improvements from
  consumers
  ([\#87](https://github.com/cynkra/cynkratemplate/issues/87)).

## cynkratemplate 0.0.2.9017

### Continuous integration

- Update ccache-action reference.

- Bump action version.

## cynkratemplate 0.0.2.9016

### Continuous integration

- Unify fledge.yaml across cynkratemplate and fledge
  ([\#86](https://github.com/cynkra/cynkratemplate/issues/86)).

## cynkratemplate 0.0.2.9015

### Chore

- Add ccache to `.gitignore` and `.Rbuildignore`.

### Continuous integration

- Create snapshot update PR against correct branch.

- Add reference to `/apply-patch` workflow in commit message.

- Clarify rationale for not deploying on schedule.

## cynkratemplate 0.0.2.9014

### Chore

- Update `.Rbuildignore`.

### Continuous integration

- Only run fledge on pushes to main.

- Tweak fledge workflow and ccache action.

## cynkratemplate 0.0.2.9013

### Continuous integration

- Prettier.

## cynkratemplate 0.0.2.9012

### Continuous integration

- Tweak fledge and ccache workflows.

## cynkratemplate 0.0.2.9011

### Continuous integration

- Cosmetics.

- Bump action versions.

- Bump version.

- Align with igraph and duckdb.

- Use clang-format-21.

- Harmonize.

## cynkratemplate 0.0.2.9010

### Chore

- Auto-update from GitHub Actions.

  Run:
  <https://github.com/cynkra/cynkratemplate/actions/runs/25267060822>

## cynkratemplate 0.0.2.9009

### Chore

- Auto-update from GitHub Actions.

  Run:
  <https://github.com/cynkra/cynkratemplate/actions/runs/22789328875>

## cynkratemplate 0.0.2.9008

### Continuous integration

- Fix comment
  ([\#84](https://github.com/cynkra/cynkratemplate/issues/84)).

- Tweaks ([\#83](https://github.com/cynkra/cynkratemplate/issues/83)).

- Test all R versions on branches that start with cran-
  ([\#82](https://github.com/cynkra/cynkratemplate/issues/82)).

## cynkratemplate 0.0.2.9007

### Continuous integration

- Install binaries from r-universe for dev workflow
  ([\#81](https://github.com/cynkra/cynkratemplate/issues/81)).

## cynkratemplate 0.0.2.9006

### Continuous integration

- Fix reviewdog and add commenting workflow
  ([\#80](https://github.com/cynkra/cynkratemplate/issues/80)).

## cynkratemplate 0.0.2.9005

### Chore

- Auto-update from GitHub Actions.

  Run:
  <https://github.com/cynkra/cynkratemplate/actions/runs/17450844942>

### Continuous integration

- Use workflows for fledge
  ([\#79](https://github.com/cynkra/cynkratemplate/issues/79)).

- Sync ([\#78](https://github.com/cynkra/cynkratemplate/issues/78)).

- Use reviewdog for external PRs
  ([\#77](https://github.com/cynkra/cynkratemplate/issues/77)).

- Cleanup and fix macOS
  ([\#76](https://github.com/cynkra/cynkratemplate/issues/76)).

- Format with air, check detritus, better handling of `extra-packages`
  ([\#75](https://github.com/cynkra/cynkratemplate/issues/75)).

## cynkratemplate 0.0.2.9004

### Continuous integration

- Enhance permissions for workflow
  ([\#74](https://github.com/cynkra/cynkratemplate/issues/74)).

## cynkratemplate 0.0.2.9003

### Continuous integration

- Permissions, better tests for missing suggests, lints
  ([\#73](https://github.com/cynkra/cynkratemplate/issues/73)).

## cynkratemplate 0.0.2.9002

### Continuous integration

- Only fail covr builds if token is given
  ([\#72](https://github.com/cynkra/cynkratemplate/issues/72)).

- Always use `_R_CHECK_FORCE_SUGGESTS_=false`
  ([\#71](https://github.com/cynkra/cynkratemplate/issues/71)).

## cynkratemplate 0.0.2.9001

### Continuous integration

- Correct installation of xml2
  ([\#69](https://github.com/cynkra/cynkratemplate/issues/69)).

## cynkratemplate 0.0.2.9000

### Features

- Update the top navbar according to the new design
  ([\#55](https://github.com/cynkra/cynkratemplate/issues/55),
  [\#63](https://github.com/cynkra/cynkratemplate/issues/63)).

### Continuous integration

- Explain ([\#68](https://github.com/cynkra/cynkratemplate/issues/68)).

- Add xml2 for covr, print testthat results
  ([\#67](https://github.com/cynkra/cynkratemplate/issues/67)).

- Change workflow as this is not meant for CRAN
  [@krlmlr](https://github.com/krlmlr).

- Fix ([\#66](https://github.com/cynkra/cynkratemplate/issues/66)).

- Sync ([\#65](https://github.com/cynkra/cynkratemplate/issues/65)).

### Documentation

- Increment version number.

## cynkratemplate 0.0.1.9008

### Chore

- Auto-update from GitHub Actions.

  Run:
  <https://github.com/cynkra/cynkratemplate/actions/runs/14607314672>

## cynkratemplate 0.0.1.9007

### Bug fixes

- List renovate.json in .Rbuildignore.

### Chore

- Fix RCC.

- Auto-update from GitHub Actions.

  Run:
  <https://github.com/cynkra/cynkratemplate/actions/runs/14280339496>

#### deps

- Update nick-fields/retry action to v3
  ([\#50](https://github.com/cynkra/cynkratemplate/issues/50)).

#### deps

- Update peter-evans/create-pull-request action to v6
  ([\#51](https://github.com/cynkra/cynkratemplate/issues/51)).

#### deps

- Update dessant/lock-threads action to v5
  ([\#47](https://github.com/cynkra/cynkratemplate/issues/47)).

#### deps

- Update actions/cache action to v4
  ([\#48](https://github.com/cynkra/cynkratemplate/issues/48)).

### Continuous integration

- Sync ([\#59](https://github.com/cynkra/cynkratemplate/issues/59)).

- cynkratemplate to be continuously deployed.

### Documentation

- Add cynkra’s ROR
  ([\#56](https://github.com/cynkra/cynkratemplate/issues/56)).

- Set BS version explicitly for now.

  <https://github.com/cynkra/cynkratemplate/issues/53>

## cynkratemplate 0.0.1.9006

- Internal changes only.

## cynkratemplate 0.0.1.9005

- Merge pull request
  [\#42](https://github.com/cynkra/cynkratemplate/issues/42) from
  cynkra/maelle-patch-2.

## cynkratemplate 0.0.1.9004

- Internal changes only.

## cynkratemplate 0.0.1.9003

- Internal changes only.

## cynkratemplate 0.0.1.9002

- Internal changes only.

## cynkratemplate 0.0.1.9001

### Features

- Use_cynkra_pkgdown()
  ([\#6](https://github.com/cynkra/cynkratemplate/issues/6),
  [\#28](https://github.com/cynkra/cynkratemplate/issues/28),
  [\#29](https://github.com/cynkra/cynkratemplate/issues/29)).

### Uncategorized

- Harmonize yaml formatting.

- Revert changes to matrix section.

- Merge pull request
  [\#25](https://github.com/cynkra/cynkratemplate/issues/25) from
  cynkra/docs-logo-nav.

Improve logo for navbar & footer

- Merge pull request
  [\#18](https://github.com/cynkra/cynkratemplate/issues/18) from
  maelle/bs5.

- Merge branch ‘main’ of github.com:cynkra/cynkratemplate.

## cynkratemplate 0.0.1.9000

- Added a `NEWS.md` file to track changes to the package.
