test_that("only matching InGef cohort entries move to the start of their quarter", {
  skip_if_not_installed("CDMConnector")
  skip_if_not_installed("duckdb")
  skip_if_not_installed("lubridate")
  expected <- dplyr::tribble(
    ~cohort_definition_id, ~subject_id, ~cohort_start_date, ~cohort_end_date, ~event_source,
    1L, 1L, "2024-01-01", "2024-03-31", "observation",
    1L, 1L, "2024-04-01", "2024-06-30", "observation",
    1L, 1L, "2024-07-01", "2024-09-30", "observation",
    1L, 1L, "2024-10-01", "2024-12-31", "observation",
    1L, 2L, "2024-03-31", "2024-03-31", "condition",
    1L, 2L, "2024-06-30", "2024-06-30", "condition",
    1L, 2L, "2024-09-30", "2024-09-30", "condition",
    1L, 2L, "2024-10-01", "2024-10-01", "observation",
    2L, 1L, "2024-06-30", "2024-06-30", "condition"
  ) |>
    dplyr::mutate(dplyr::across(dplyr::ends_with("_date"), as.Date))

  patients <- jsonlite::read_json(
    test_path("testCases", "ingef_outpatient.json"), simplifyVector = TRUE
  )
  con <- DBI::dbConnect(duckdb::duckdb())
  on.exit(DBI::dbDisconnect(con, shutdown = TRUE), add = TRUE)
  cdm <- omopgenerics::emptyCdmReference("InGef", cdmVersion = "5.4") |>
    omopgenerics::emptyOmopTable("observation") |>
    omopgenerics::emptyOmopTable("condition_occurrence") |>
    omopgenerics::insertCdmTo(CDMConnector::dbSource(con, writeSchema = "main"))
  for (table in names(cdm)) {
    DBI::dbAppendTable(con, table, patients[[table]])
  }

  conditions <- cdm$condition_occurrence |>
    dplyr::transmute(
      cohort_definition_id = dplyr::if_else(condition_concept_id == 201826L, 1L, 2L),
      subject_id = person_id, cohort_start_date = condition_start_date, event_source = "condition"
    )
  observations <- cdm$observation |>
    dplyr::filter(observation_concept_id == 1340222L, value_as_concept_id == 201826L) |>
    dplyr::distinct(person_id, observation_date) |>
    dplyr::transmute(
      cohort_definition_id = 1L, subject_id = person_id,
      cohort_start_date = observation_date, event_source = "observation"
    )
  cdm$diagnoses <- conditions |>
    dplyr::union_all(observations) |>
    dplyr::mutate(cohort_end_date = cohort_start_date, .before = event_source) |>
    dplyr::compute(name = "diagnoses")
  cdm$diagnoses <- omopgenerics::newCohortTable(
    cdm$diagnoses,
    cohortCodelistRef = dplyr::tibble(
      cohort_definition_id = 1:2, codelist_name = c("diabetes", "hypertension"),
      concept_id = c(201826L, 320128L), codelist_type = "index event"
    )
  )

  cdm <- adjustInGefCohort(cdm, "diagnoses")

  DBI::dbReadTable(con, "diagnoses") |>
    dplyr::arrange(cohort_definition_id, subject_id, cohort_end_date) |>
    expect_equal(as.data.frame(expected))

  cdm$diagnoses |>
    omopgenerics::attrition() |>
    dplyr::as_tibble() |>
    dplyr::filter(reason == "Adjust outpatient cohort start dates") |>
    dplyr::arrange(cohort_definition_id) |>
    dplyr::select(cohort_definition_id, number_records, number_subjects) |>
    expect_equal(dplyr::tibble(
      cohort_definition_id = 1:2, number_records = c(8L, 1L), number_subjects = c(2L, 1L)
    ))
})

test_that("an empty InGef cohort stays empty", {
  skip_if_not_installed("omopgenerics")
  skip_if_not_installed("lubridate")
  cdm <- omopgenerics::emptyCdmReference("InGef", cdmVersion = "5.4") |>
    omopgenerics::emptyOmopTable("observation") |>
    omopgenerics::emptyCohortTable("diagnoses")

  cdm <- adjustInGefCohort(cdm, "diagnoses")

  cdm$diagnoses |>
    dplyr::pull(cohort_start_date) |>
    expect_equal(as.Date(character()))
})
