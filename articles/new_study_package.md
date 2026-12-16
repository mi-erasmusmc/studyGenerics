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
    │   ├── merge.R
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
