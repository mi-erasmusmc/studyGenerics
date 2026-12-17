# Create a Study Package

Use
[`insertStructure()`](https://mi-erasmusmc.github.io/studyGenerics/reference/insertStructure.md)
to create a study package with three objectives. Start in a fresh R
session with `studyGenerics` installed. If needed, install the packages
used to create the documentation and tests.

``` r

install.packages(c("rmarkdown", "testthat"))
```

## Create the study package

The example uses a temporary folder. For your own study, replace
`study_path` with the path to a new folder. Set `n_obj` to the number of
objectives in your study.

``` r

study_path <- tempfile("P1-C1-001-")
dir.create(study_path)

studyGenerics::insertStructure(
  studyName = "P1-C1-001",
  path = study_path,
  n_obj = 3
)
list.files(file.path(study_path, "R"))
```

The package name is `P1C1001`. Look for `objective1.R`, `objective2.R`
and `objective3.R` among the generated files.

    studyPackage/
    ├── DESCRIPTION
    ├── NAMESPACE
    ├── R/
    │   ├── createCohorts.R
    │   ├── runStudy.R
    │   ├── runDiagnostics.R
    │   ├── utils.R
    │   ├── globals.R
    │   ├── mergeResults.R
    │   └── objective1.R, objective2.R, objective3.R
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

## Prepare the study for development

The generated files are a starting point. Add your concept sets to
`inst/concept_sets/` and write the analysis for each objective in `R/`.
Update `DESCRIPTION` with the packages your study uses.

For these steps, use a permanent folder. A temporary folder is deleted
when you close R. Open the study folder as a new project and initialise
`renv` with internet access. If R restarts, continue in the same
project.

``` r

stopifnot(file.exists("DESCRIPTION"), !file.exists("renv.lock"))
renv::init(bare = TRUE)
```

The generated scripts use `studyGenerics`. Add it to `DESCRIPTION` so
`renv` records it alongside the other study dependencies.

``` r

renv::install("mi-erasmusmc/studyGenerics")
usethis::use_dev_package("studyGenerics", remote = "mi-erasmusmc/studyGenerics")
renv::install()
renv::snapshot()
stopifnot("studyGenerics" %in% names(renv::lockfile_read("renv.lock")$Packages))
```

Commit the lockfile with the study. Run `devtools::document()` and
`devtools::check()` once you have implemented the objectives.

## Archive and merge partner results

The study team keeps the original ZIPs returned by data partners under
`archiving/execution/01. Data/`. Create a folder for each run and a
subfolder for each partner. Keep one selected ZIP per partner and
analysis in a run. Put reruns in a separate run folder.

In this example, the first run collected diagnostics and the second
collected study results.

``` text
archiving/execution/01. Data/
├── 01. Run 1/
│   ├── IPCI/results_diagnostics_IPCI_20261201.zip
│   └── SIDIAP/results_diagnostics_SIDIAP_20261201.zip
└── 02. Run 2/
    ├── IPCI/results_IPCI_20261215.zip
    └── SIDIAP/results_SIDIAP_20261215.zip
```

From the study project root, source the generated script and pass each
function the folder for a single run and the Shiny app directory.

``` r

source("R/mergeResults.R")
mergeDiagnostics("archiving/execution/01. Data/01. Run 1", "extras/shiny")
mergeStudy("archiving/execution/01. Data/02. Run 2", "extras/shiny")
```

Both functions search the partner folders recursively, extract ZIPs to a
temporary folder and combine CSVs exported by
[`omopgenerics::exportSummarisedResult()`](https://darwin-eu.github.io/omopgenerics/reference/exportSummarisedResult.html).
Each saves a `summarised_result` that you can load with
[`readRDS()`](https://rdrr.io/r/base/readRDS.html).

| Function | CSV files in the selected ZIPs | Output relative to the app directory |
|:---|:---|:---|
| `mergeDiagnostics()` | Files starting with `diagnostics_` | `results_diagnostics/diagnostics.rds` |
| `mergeStudy()` | All other CSV files | `results/study.rds` |

Rerunning a merge replaces its RDS file and leaves the original ZIPs
unchanged. The generated `.gitignore` and `.Rbuildignore` exclude the
archive and both output folders shown here.
