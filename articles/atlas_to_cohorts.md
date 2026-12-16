# From ATLAS to Study Cohorts

Create two cohorts from one concept set. The example uses a sample OMOP
database, so you can run steps 1 to 3 without access to ATLAS or patient
data.

Start in a fresh R session with `studyGenerics` installed. If needed,
install the packages used in the example.

``` r

install.packages(c("CodelistGenerator", "CohortConstructor", "lubridate"))
```

## 1. Prepare a concept set

The sample database contains two concepts for osteoarthritis. Save them
together in a JSON file. The IDs in this example belong to the sample
vocabulary.

``` r

cdm <- CodelistGenerator::mockVocabRef()
folder <- tempfile("concepts-")
dir.create(folder)

conditions <- omopgenerics::newConceptSetExpression(list(
  conditions = dplyr::tibble(concept_id = c(4L, 5L))
))
omopgenerics::exportConceptSetExpression(conditions, path = folder)
```

## 2. Create one cohort per concept

Import the JSON file and use
[`codelistByConcept()`](https://mi-erasmusmc.github.io/studyGenerics/reference/codelistByConcept.md)
to create one codelist entry per included concept. Use lowercase names
with underscores for the cohorts.

``` r

sets <- omopgenerics::importConceptSetExpression(folder, type = "json")
codes <- studyGenerics::codelistByConcept(cdm, sets)
names(codes) <- tolower(gsub(" ", "_", names(codes)))

cdm$diagnoses <- CohortConstructor::conceptCohort(
  cdm = cdm, conceptSet = codes, name = "diagnoses"
)
omopgenerics::settings(cdm$diagnoses)
omopgenerics::cohortCount(cdm$diagnoses)
```

You should see one hip cohort and one knee cohort. Each contains one
person with a record during their observation period.

## 3. Adjust outpatient dates for InGef

This step only applies to studies that use this InGef date adjustment.
To see the effect, give both sample entries the same start and end date.
Add an outpatient observation for the knee concept only.

``` r

cdm$diagnoses <- cdm$diagnoses |>
  dplyr::mutate(
    cohort_start_date = as.Date("2010-03-31"),
    cohort_end_date = as.Date("2010-03-31")
  )

cdm <- omopgenerics::insertTable(
  cdm, "observation",
  dplyr::tibble(
    observation_id = 1L, person_id = 1L,
    observation_concept_id = 1340222L,
    observation_date = as.Date("2010-03-31"),
    observation_type_concept_id = 0L,
    value_as_concept_id = 4L
  )
)

cdm <- studyGenerics::adjustInGefCohort(cdm, "diagnoses")
cdm$diagnoses
```

The knee entry now starts on 1 January. The hip entry still starts on 31
March. Both end on 31 March. The function adjusts existing entries and
uses the cohort codelist to identify matches.

## Use your own ATLAS concept set

For a real study, replace step 1 with the download below. Use your
study’s CDM reference as `cdm`. Configure `ATLAS_TOKEN` in your user
`.Renviron` if required. Restart R after changing that file. Install the
two extra packages for the download if needed.

``` r

install.packages(c("httr", "RJSONIO"))
```

Use the WebAPI for your study and replace `5305` with a concept set ID
you can access. The example downloads one set into a new folder.

``` r

destination <- tempfile("atlas-")
downloaded <- studyGenerics::pullConceptsAtlas(
  conceptSetList = 5305,
  conceptSetType = "conditions",
  outputDir = destination,
  baseUrl = "https://atlas.darwin-eu.org/WebAPI",
  deletePrevious = FALSE
)
folder <- file.path(destination, "conditions")
downloaded$fileName
```

Run step 2 with a new table name in your study’s write schema. Check the
concept names and IDs before creating the cohorts. The sample data
changes in step 3 are for the example database only.
