## Resubmission of studyGenerics 0.3.0

### Changes in response to CRAN review

* The version-control helpers report completion with suppressible messages.
* File-writing functions take explicit output paths. The `insertStructure()`
  example uses the temporary study directory for both documentation and checking.
* Creating a study declares its dependencies. Installation is a separate step
  requested by the user. Examples and vignettes do not install packages during
  checks. The integration test for the explicit offline installer skips on CRAN.
* The cellar test checks the installed fixture with `packageVersion()` in the
  specified library. The package and its tests no longer call `installed.packages()`.

### R CMD check results

On 7 December 2026, the same source tarball was checked with `R CMD check --as-cran`
on macOS 27.0.1 (arm64).

| R version | Errors | Warnings | Notes |
| --- | ---: | ---: | ---: |
| 4.4.1 | 0 | 0 | 2 |
| R-devel 4.7.0 (2026-12-06 r91035) | 0 | 0 | 1 |

Both versions reported the incoming feasibility note for a new submission.
R 4.4.1 also reported that it could not verify the current time. Both runs
passed 134 test assertions and skipped six CRAN-excluded tests. The examples,
vignette rebuilds, and PDF and HTML manuals passed on both versions.
The offline restoration test also passed separately outside CRAN mode.

## Third-party code

* The package includes adapted concept-set retrieval helpers from
  ROhdsiWebApi, licensed under Apache License 2.0. Upstream copyright,
  source revision, and modifications are documented in `inst/COPYRIGHTS`.
  studyGenerics does not depend on ROhdsiWebApi; the optional dependencies
  used by these helpers (httr, RJSONIO, lubridate, and rlang) are on CRAN.
