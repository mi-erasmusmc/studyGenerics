
<!-- README.md is generated from README.Rmd. Please edit that file -->

# studyGenerics

<!-- badges: start -->

[![R-CMD-check](https://github.com/mi-erasmusmc/studyGenerics/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/mi-erasmusmc/studyGenerics/actions/workflows/R-CMD-check.yaml)
[![Codecov test
coverage](https://codecov.io/gh/mi-erasmusmc/studyGenerics/graph/badge.svg)](https://app.codecov.io/gh/mi-erasmusmc/studyGenerics)
<!-- badges: end -->

`studyGenerics` provides small, tested functions for common tasks in
OMOP-CDM study packages developed at the Erasmus MC Department of
Medical Informatics.

## Installation

You can install studyGenerics from CRAN or the latest development
version from [GitHub](https://github.com/) with:

``` r
# CRAN download
install.packages("studyGenerics")

# install.packages("remotes")
remotes::install_github("mi-erasmusmc/studyGenerics")
```

### Create a study package

Create the standard study-package folders, scripts, tests, and
documentation. Use `n_obj` to set the number of objective scripts.

``` r
studyGenerics::insertStructure(
  studyName = "P1-C1-001",
  path = "/path/to/P1-C1-001",
  n_obj = 3
)
```

It adds the following files and folders to an existing study package:

    studyPackage/
    ├── R/
    │   ├── createCohorts.R
    │   ├── runStudy.R
    │   ├── runDiagnostics.R
    │   ├── utils.R
    │   ├── globals.R
    │   ├── merge.R
    │   └── objective1.R, ..., objective<n_obj>.R
    ├── inst/
    │   ├── cohorts/
    │   └── concept_sets/
    ├── extras/
    │   ├── CodeToRun.R
    │   └── pullConceptSetsFromAtlas.R
    ├── man/
    ├── tests/
    │   └── testthat/test-*.R
    ├── instructions.md
    ├── LICENSE.md
    ├── NEWS.md
    └── README.Rmd

From the new project, run `renv::init(bare = TRUE)`, `renv::install()` and
`renv::snapshot()` to install the declared dependencies and create the lockfile
for study partners.

### Download concept sets from ATLAS

Use `pullConceptsAtlas()` to save ATLAS concept-set definitions in an
explicit output directory. It requires access to the ATLAS WebAPI.

``` r
studyGenerics::pullConceptsAtlas(
  conceptSetList = c(12345),
  conceptSetType = "example",
  outputDir = file.path(tempdir(), "concept_sets"),
  baseUrl = "https://atlas.darwin-eu.org/WebAPI"
)
```

### Manage study files

Use the shared functions to validate data-partner names and create,
archive, or extract study results.

``` r
studyGenerics::arrangeCdmNames(labels)

studyGenerics::createResultsDir(
  outputDir,
  dbname
)

studyGenerics::zipStudyFiles(
  resultsDirName,
  outputDir,
  dbname
)

studyGenerics::unZipStudyFiles(
  path,
  pattern,
  negate,
  recursive,
  outputDir
)
```

### Updating summarised results

Use `updateColumnValues()` to replace values in a summarised-result
column, for example when preparing clearer cohort labels for
presentation.

``` r
studyGenerics::updateColumnValues(
  summarised_result = summarised_result,
  names_map = c(
    "old_cohort_name" = "Clear cohort name"
  ),
  variable = "group_level"
)
```

### Install a study on an offline Windows machine

For the full walkthrough, see [Installing and Running a Study on an
Air-Gapped
Machine](https://mi-erasmusmc.github.io/studyGenerics/articles/air_gapped_study.html).

**1. Build the cellar on a machine with internet access.** Open R in the study
project that contains `renv.lock` with `studyGenerics` and `jsonvalidate` installed.
Set `targetR` to the Windows machine’s R
major and minor version. This example uses R 4.4.

```r
studyGenerics::packageCellar(path = "../cellar", targetR = "4.4")
```

Check `cellar.lock` for the versions saved, including any pinned GitHub packages.
Copy the study project and the whole `cellar` folder to Windows. Include Rtools
and its build dependencies if a source package needs compilation. For a study
using JDBC, also provide Java and the database driver JAR before going offline.

**2. Install the tools on Windows.** The example assumes you copied the folders
to `C:/offline/study` and `C:/offline/cellar`. Before opening the study, run
these commands in a terminal.

```sh
Rscript --vanilla "C:/offline/cellar/bootstrap/INSTALL.R"
R --vanilla
```

**3. Restore and check the study library.** Run the following in the new R session.

```r
.libPaths(c("C:/offline/studyGenerics-library", .libPaths()))
studyGenerics::installCellar(path = "C:/offline/cellar", project = "C:/offline/study")
```

Wait for the message confirming the number of verified packages. If installation
fails, send the error to the study team. After verification, close R and open
the study project. From the project root, run
`install.packages(".", repos = NULL, type = "source")` to install the study
package. Continue with the study configuration. Skip the online setup commands
in `instructions.md` and `extras/CodeToRun.R`. Renv may report that the project
is out of sync when the Windows binaries differ from the original lockfile.

### Version control workflow

Configure `GITHUB_PAT` in `.Renviron`, then create an issue and branch,
open a pull request, and return to the latest `develop` branch.

``` r
# Create a GitHub issue and check out a branch named after it
studyGenerics::issueOpen(
  title = "Add study outcome",
  body = "Describe the planned change.",
  newBranch = TRUE
)

# After committing and pushing the branch, create a pull request to develop
studyGenerics::pullRequest(
  title = "Add study outcome",
  body = "Describe the implemented change.",
  base = "develop"
)

# After the pull request is merged, return to the latest develop branch
studyGenerics::devCheckout()
```
