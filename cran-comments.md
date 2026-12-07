## studyGenerics 0.3.0 release candidate

On 7 December 2026, `R CMD check --as-cran` on macOS arm64 with R 4.4.1
reported 0 errors, 0 warnings and 2 notes for the source tarball.
The notes identified a new submission and an inability to verify the current time.
The examples, vignettes, and PDF and HTML manuals passed.
The test suite passed 51 assertions and skipped 10 tests in CRAN mode.

Hold submission until the cross-platform integration failures and the outstanding
CRAN reviewer requests on automatic package installation and `installed.packages()`
are resolved. [Package checks](https://github.com/mi-erasmusmc/studyGenerics/actions/runs/46726850111),
[reviewer feedback](https://github.com/mi-erasmusmc/studyGenerics/issues/155),
[cellar test follow-up](https://github.com/mi-erasmusmc/studyGenerics/issues/164).

## Third-party code

* The package includes adapted concept-set retrieval helpers from
  ROhdsiWebApi, licensed under Apache License 2.0. Upstream copyright,
  source revision, and modifications are documented in `inst/COPYRIGHTS`.
  studyGenerics does not depend on ROhdsiWebApi; the optional dependencies
  used by these helpers (httr, RJSONIO, lubridate, and rlang) are on CRAN.
