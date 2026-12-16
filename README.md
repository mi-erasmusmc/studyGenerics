
<!-- README.md is generated from README.Rmd. Please edit that file -->

# studyGenerics

<!-- badges: start -->

[![R-CMD-check](https://github.com/mi-erasmusmc/studyGenerics/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/mi-erasmusmc/studyGenerics/actions/workflows/R-CMD-check.yaml)
[![Codecov test
coverage](https://codecov.io/gh/mi-erasmusmc/studyGenerics/graph/badge.svg)](https://app.codecov.io/gh/mi-erasmusmc/studyGenerics)
<!-- badges: end -->

`studyGenerics` provides R functions to develop and run studies using
the OMOP Common Data Model. The Department of Medical Informatics at
Erasmus MC developed the package.

## Installation

With R 4.2.0 or later, install the package from
[GitHub](https://github.com/mi-erasmusmc/studyGenerics).

``` r
install.packages("remotes")  # Skip if already installed
remotes::install_github("mi-erasmusmc/studyGenerics")
```

## Create a study package

Create the folders, scripts, tests and documentation for a new study.

[Create a Study
Package](https://mi-erasmusmc.github.io/studyGenerics/articles/new_study_package.html)

## Prepare concept sets and cohorts

Download concept sets from ATLAS, create codelists and adjust cohort
dates for InGef outpatient records.

[From ATLAS to Study
Cohorts](https://mi-erasmusmc.github.io/studyGenerics/articles/atlas_to_cohorts.html)

## Install a study offline

Prepare the R packages a study needs and install them on a Windows
machine without internet access.

[Installing and Running a Study on an Air-Gapped
Machine](https://mi-erasmusmc.github.io/studyGenerics/articles/air_gapped_study.html)

## Manage study execution

Check the data partner name, create the results folder, log the study
run and save the results in a ZIP file.

[Managing Study
Execution](https://mi-erasmusmc.github.io/studyGenerics/articles/study_execution.html)

## Collect and present results

Combine results from several data partners, order the databases by
country and prepare a table with readable cohort names.

[From Study Results to
Tables](https://mi-erasmusmc.github.io/studyGenerics/articles/results_to_tables.html)

## Work with GitHub

Create an issue and a branch, open a pull request and update your local
`develop` branch from R.

[A GitHub Workflow for Study
Development](https://mi-erasmusmc.github.io/studyGenerics/articles/github_workflow.html)
