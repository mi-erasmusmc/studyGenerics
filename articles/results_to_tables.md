# From Study Results to Tables

This example combines two ZIP files and creates a table with one column
per database and cohort. It uses fictional data for both sites.

Start with `studyGenerics` installed. If needed, install the packages
used in the example. The table requires `omopgenerics` 1.4.1 or later.

``` r

install.packages(c("PatientProfiles", "CohortCharacteristics", "readr", "visOmopResults"))
if (packageVersion("omopgenerics") < "1.4.1") {
  install.packages("omopgenerics", type = "source")
}
```

## 1. Create two example ZIP files

If you already have ZIP files with summaries from
[`PatientProfiles::summariseResult()`](https://darwin-eu.github.io/PatientProfiles/reference/summariseResult.html),
set `incoming` to their folder and start at step 2.

``` r

incoming <- tempfile("archives-")

for (dbname in c("IPCI", "SIDIAP")) {
  directories <- studyGenerics::createResultsDir(incoming, dbname)
  patients <- dplyr::tibble(
    subject_id = 1:12,
    cohort_name = rep(c("new_users", "prior_users"), each = 6),
    age = c(50:55, 60:65) + if (dbname == "SIDIAP") 5 else 0
  )
  result <- PatientProfiles::summariseResult(
    patients, group = "cohort_name", variables = "age", estimates = "mean"
  ) |>
    dplyr::mutate(cdm_name = dbname)

  omopgenerics::exportSummarisedResult(result, path = directories$resultsDir)
  studyGenerics::zipStudyFiles(
    outputDir = directories$outputDir,
    resultsDirName = directories$resultsDirName,
    dbname = dbname
  )
}
```

## 2. Extract and import the results

Use a new folder for the extracted files. Each ZIP contains a results
folder, so search the subfolders when importing the CSV files.

``` r

extracted <- tempfile("extracted-")
studyGenerics::unZipStudyFiles(
  path = incoming, recursive = TRUE, outputDir = extracted
)
results <- omopgenerics::importSummarisedResult(extracted, recursive = TRUE)
```

## 3. Prepare the table

Order the databases by country and replace the cohort names with the
labels you want to display. The names on the left must match the values
in `group_level`.

``` r

databases <- studyGenerics::arrangeCdmNames(unique(results$cdm_name))
results <- studyGenerics::updateColumnValues(
  summarised_result = results,
  names_map = c(new_users = "New users", prior_users = "Prior users"),
  variable = "group_level"
)

characteristics <- studyGenerics::asCohortCharacteristicsResult(results) |>
  studyGenerics::arrangeSummarisedResult(order = list(cdm_name = databases))
ageTable <- CohortCharacteristics::tableCharacteristics(
  characteristics,
  type = "tibble",
  .options = list(includeHeaderName = FALSE, includeHeaderKey = FALSE)
)
ageTable
```

SIDIAP appears before IPCI because Spain comes before the Netherlands in
the package’s list of data partners. Check the mean ages against the
example data.

| Database | New users | Prior users |
|:---------|----------:|------------:|
| SIDIAP   |      57.5 |        67.5 |
| IPCI     |      52.5 |        62.5 |

## 4. Set the order of strata and medications

The order of the columns in the list sets their priority. Here we show
male, female and overall results, with medications B, A and C in each
stratum. Any unlisted values appear last and keep their original labels.

``` r

medications <- dplyr::tibble(
  subject_id = 1:10,
  cohort_name = "New users",
  sex = rep(c("Female", "Male"), 5),
  medication = rep(c("A", "B", "C"), c(2, 5, 3))
) |>
  PatientProfiles::summariseResult(
    group = "cohort_name", strata = "sex", variables = "medication",
    estimates = c("count", "percentage")
  ) |>
  studyGenerics::asCohortCharacteristicsResult() |>
  dplyr::filter(variable_name == "medication")

medTable <- medications |>
  studyGenerics::arrangeSummarisedResult(order = list(
    strata_level = c("Male", "Female", "overall"),
    variable_level = c("B", "A", "C")
  )) |>
  CohortCharacteristics::tableCharacteristics(
    header = "cohort_name", type = "tibble",
    .options = list(includeHeaderName = FALSE, includeHeaderKey = FALSE)
  )
medTable
```

## 5. Rank medications by percentage

To show the most common medications first, sort the summary before
formatting the counts and percentages. Each result ID, database, group
and stratum has its own ranking. For a table with a single ranking,
select the population of interest first.

``` r

rankedTable <- medications |>
  dplyr::filter(strata_name == "overall") |>
  studyGenerics::arrangeByEstimate(estimate = "percentage") |>
  CohortCharacteristics::tableCharacteristics(
    header = "cohort_name", type = "tibble",
    .options = list(includeHeaderName = FALSE, includeHeaderKey = FALSE)
  )
rankedTable
```

The rows now show B (50%), C (30%) and A (20%). Use `descending = FALSE`
for the reverse order. Suppressed and missing percentages come last in
both directions.
