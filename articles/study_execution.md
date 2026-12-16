# Managing Study Execution

This example shows how to use `studyGenerics` inside a study’s
`runStudy()` function. You will calculate the mean age in two cohorts
and save the results in a ZIP file.

Start in a fresh R session with `studyGenerics` installed. If you also
want to make a table, run the installation block in [From Study Results
to
Tables](https://mi-erasmusmc.github.io/studyGenerics/articles/results_to_tables.md)
first. For this example alone, you only need to add `PatientProfiles`.

``` r

install.packages("PatientProfiles")
```

## 1. Set up the study run

Check the data partner name before creating the results folder. Start
the loggers there so the log and the results travel together.

``` r

runStudy <- function(patients, dbname, outputDir) {
  studyGenerics::assertCdmNames(dbname)
  directories <- studyGenerics::createResultsDir(outputDir, dbname)
  studyGenerics::setLoggers(directories$resultsDir)
  on.exit(ParallelLogger::clearLoggers(), add = TRUE)

  ParallelLogger::logInfo("Calculating mean age by cohort")
  result <- PatientProfiles::summariseResult(
    patients, group = "cohort_name", variables = "age", estimates = "mean"
  ) |>
    dplyr::mutate(cdm_name = dbname)

  omopgenerics::exportSummarisedResult(
    result, path = directories$resultsDir, minCellCount = 5
  )

  archive <- studyGenerics::zipStudyFiles(
    outputDir = directories$outputDir,
    resultsDirName = directories$resultsDirName,
    dbname = dbname
  )
  file.path(directories$resultsDir, archive)
}
```

For your own study, replace the calculation with your study objectives
and use the minimum cell count agreed for your study.

## 2. Run the example

These 12 people are fictional. The example uses `IPCI` as a valid data
partner name and writes to a new temporary folder.

``` r

patients <- dplyr::tibble(
  subject_id = 1:12,
  cohort_name = rep(c("new_users", "prior_users"), each = 6),
  age = c(50:55, 60:65)
)

archive <- runStudy(patients, dbname = "IPCI", outputDir = tempfile("study-"))
archive
utils::unzip(archive, list = TRUE)$Name
```

The archive is in `results_IPCI`. It contains `log.txt` and a CSV file
with the summary. Check both files before sharing the ZIP with the study
team. The example clears the session’s loggers when the function exits.

To use this ZIP in [From Study Results to
Tables](https://mi-erasmusmc.github.io/studyGenerics/articles/results_to_tables.md),
keep the same R session open, set `incoming <- dirname(archive)` and
start at step 2. You will see results for IPCI only.
