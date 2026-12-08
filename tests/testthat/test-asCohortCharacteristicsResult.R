test_that("PatientProfiles estimates render under the correct cohort headers", {
  skip_if_not_installed("PatientProfiles")
  skip_if_not_installed("CohortCharacteristics")
  skip_if_not_installed("visOmopResults")
  patients <- jsonlite::read_json(
    test_path("testCases", "cohort_characteristics.json"), simplifyVector = TRUE
  )
  analysis <- patients$person |>
    dplyr::transmute(
      subject_id = person_id,
      cohort_name = dplyr::if_else(gender_concept_id == 8532L, "A", "B"),
      age = 2020L - year_of_birth
    ) |>
    dplyr::as_tibble()

  summary <- PatientProfiles::summariseResult(
    analysis, group = "cohort_name", variables = "age", estimates = "mean"
  )
  result <- asCohortCharacteristicsResult(summary)
  expect_s3_class(result, "summarised_result")
  expect_named(result, names(summary))
  for (column in names(summary)) {
    expect_identical(result[[column]], summary[[column]])
  }
  settings <- omopgenerics::settings(result)
  expect_identical(settings$result_type, "summarise_characteristics")
  expect_identical(settings$package_name, "CohortCharacteristics")
  expect_identical(settings$package_version, as.character(utils::packageVersion("CohortCharacteristics")))

  tab <- CohortCharacteristics::tableCharacteristics(result, type = "tibble")
  cohortA <- tab[[which(endsWith(names(tab), "[header_level]A"))]]
  cohortB <- tab[[which(endsWith(names(tab), "[header_level]B"))]]
  subjectCount <- tab[["Variable name"]] == "number subjects"
  meanAge <- tab[["Variable name"]] == "age"
  expect_equal(as.numeric(cohortA[subjectCount]), 2)
  expect_equal(as.numeric(cohortB[subjectCount]), 1)
  expect_equal(as.numeric(cohortA[meanAge]), 55)
  expect_equal(as.numeric(cohortB[meanAge]), 40)

  overall <- PatientProfiles::summariseResult(analysis, variables = "age", estimates = "mean") |>
    asCohortCharacteristicsResult() |>
    CohortCharacteristics::tableCharacteristics(header = "cdm_name", type = "tibble")
  overall |>
    dplyr::filter(`Variable name` == "age") |>
    dplyr::pull(dplyr::last_col()) |>
    as.numeric() |>
    expect_equal(50)
})

test_that("a group override describes grouping dimensions already present in the rows", {
  skip_if_not_installed("PatientProfiles")
  skip_if_not_installed("CohortCharacteristics")
  summary <- dplyr::tibble(subject_id = 1L) |>
    PatientProfiles::summariseResult(variables = character())
  expect_error(asCohortCharacteristicsResult(summary, group = "cohort_name"), "group")
  relabelled <- dplyr::mutate(summary, group_name = "cohort_name", group_level = "A")
  converted <- asCohortCharacteristicsResult(relabelled, group = "cohort_name")
  expect_identical(omopgenerics::settings(converted)$group, "cohort_name")
  expect_identical(converted$group_level, relabelled$group_level)
  expect_error(asCohortCharacteristicsResult(relabelled, group = c("A", "B")), "group")
})

test_that("converted settings reconcile IDs, duplicates and suppression thresholds", {
  skip_if_not_installed("PatientProfiles")
  skip_if_not_installed("CohortCharacteristics")
  base <- dplyr::tibble(subject_id = 1:3) |>
    PatientProfiles::summariseResult(variables = character())
  rows <- dplyr::as_tibble(base)
  settings <- omopgenerics::settings(base) |>
    dplyr::mutate(study = "example")
  first <- omopgenerics::newSummarisedResult(rows, settings)
  second <- omopgenerics::newSummarisedResult(
    dplyr::bind_rows(rows, dplyr::mutate(rows, cdm_name = "second")),
    dplyr::mutate(settings, package_version = "0.9.0")
  )
  suppressed <- omopgenerics::suppress(first, minCellCount = 5)
  converted <- omopgenerics::bind(first, second, suppressed) |>
    asCohortCharacteristicsResult()
  settings <- omopgenerics::settings(converted)
  expect_setequal(settings$min_cell_count, c("0", "5"))
  expect_equal(nrow(settings), 2L)
  expect_true(all(settings$study == "example"))
  expect_setequal(unique(converted$result_id), settings$result_id)
  plain <- dplyr::filter(converted, result_id == settings$result_id[settings$min_cell_count == "0"])
  expect_setequal(plain$cdm_name, c("unknown", "second"))
  expect_equal(nrow(plain), 2L * nrow(base))
  converted |>
    dplyr::filter(result_id == settings$result_id[settings$min_cell_count == "5"]) |>
    dplyr::pull(estimate_value) |>
    expect_identical(suppressed$estimate_value)

  conflicting <- omopgenerics::newSummarisedResult(
    dplyr::mutate(rows, estimate_value = "9"),
    dplyr::mutate(omopgenerics::settings(first), package_version = "0.9.0")
  )
  withr::local_options(og.summarised_result.softvalidation = TRUE)
  expect_error(asCohortCharacteristicsResult(omopgenerics::bind(first, conflicting)), "conflict")
})

test_that("only source settings with rows are considered", {
  skip_if_not_installed("PatientProfiles")
  skip_if_not_installed("CohortCharacteristics")
  base <- dplyr::tibble(subject_id = 1L) |>
    PatientProfiles::summariseResult(variables = character())
  other <- omopgenerics::newSummarisedResult(
    dplyr::as_tibble(base), dplyr::mutate(omopgenerics::settings(base), result_type = "other")
  )
  mixed <- omopgenerics::bind(base, other)
  badId <- omopgenerics::settings(mixed)$result_id[omopgenerics::settings(mixed)$result_type == "other"]
  expect_error(asCohortCharacteristicsResult(mixed), paste0("result_id.*", badId))
  keep <- dplyr::filter(mixed, result_id != badId)
  expect_equal(nrow(omopgenerics::settings(asCohortCharacteristicsResult(keep))), 1L)
  empty <- asCohortCharacteristicsResult(dplyr::filter(mixed, FALSE))
  expect_s3_class(empty, "summarised_result")
  expect_equal(nrow(empty), 0L)
  expect_equal(nrow(omopgenerics::settings(empty)), 0L)
  expect_error(asCohortCharacteristicsResult(data.frame()), "summarised_result")
})
