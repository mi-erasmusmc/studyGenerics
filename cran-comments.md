## Resubmission of studyGenerics 0.3.0

### Changes in response to CRAN review

* The version-control helpers report completion with suppressible messages.
* File-writing functions take explicit output paths. The `insertStructure()`
  example uses the temporary study directory for both documentation and checking.
* Creating a study declares its dependencies. Installation is a separate step
  requested by the user. Examples and vignettes do not install packages during
  checks. The integration test for the explicit offline installer skips on CRAN.
* Cellar creation checks the priority of dependency candidates in R's system
  library. Offline verification reads each locked package's version and, when
  required, its GitHub commit from the target project library. The integration
  test checks those fields independently. All three library-wide calls to
  `installed.packages()` have been removed.

### R CMD check results

On 8 December 2026, we built the source tarball with R 4.6.2 and checked it
with `R CMD check --as-cran` on macOS 27.0.1 (arm64).

| R version | Errors | Warnings | Notes |
| --- | ---: | ---: | ---: |
| 4.4.1 | 0 | 0 | 2 |
| 4.6.2 | 0 | 0 | 1 |
| R-devel 4.7.0 (2026-12-06 r91035) | 0 | 0 | 1 |

All three runs reported the incoming feasibility note for a new submission.
R 4.4.1 also reported that it could not verify the current time. Each run
passed 194 assertions and skipped eight CRAN-excluded tests. The examples,
vignette rebuilds, and PDF and HTML manuals passed on all three versions.
All 74 cellar assertions passed outside CRAN mode on R 4.4.1, including the
offline restore.

## Third-party code

* The package includes adapted concept-set retrieval helpers from
  ROhdsiWebApi, licensed under Apache License 2.0. Upstream copyright,
  source revision, and modifications are documented in `inst/COPYRIGHTS`.
  studyGenerics does not depend on ROhdsiWebApi; the optional dependencies
  used by these helpers (httr, RJSONIO, lubridate, and rlang) are on CRAN.
